import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:myreader/features/community/domain/chat_models.dart';

/// Error from the community server with a message that can be shown as-is.
class ChatException implements Exception {
  const ChatException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// A community session returned by the server.
class ChatSession {
  const ChatSession({required this.token, required this.user});

  final String token;
  final ChatUser user;
}

/// REST client for the community chat server (see server/chat/server.js).
class ChatApi {
  ChatApi({required this.baseUrl, http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Future<ChatSession> createSession({required String username, required String deviceId}) async {
    final Map<String, dynamic> map = await _request(
      'POST',
      '/api/session',
      body: <String, dynamic>{'username': username, 'deviceId': deviceId},
    );
    final String token = map['token'] is String ? map['token'] as String : '';
    final ChatUser? user = ChatUser.fromJson(map['user']);
    if (token.isEmpty || user == null) throw const ChatException('The server sent an invalid session.');
    return ChatSession(token: token, user: user);
  }

  Future<ChatUser> me(String token) async {
    final ChatUser? user = ChatUser.fromJson((await _request('GET', '/api/me', token: token))['user']);
    if (user == null) throw const ChatException('The server sent an invalid profile.');
    return user;
  }

  Future<List<ChatChannel>> channels(String token) async {
    final Map<String, dynamic> map = await _request('GET', '/api/channels', token: token);
    return _parseList(map['channels'], ChatChannel.fromJson);
  }

  Future<ChatChannel> createChannel(String token, {required String name, required String kind, String description = ''}) async {
    final Map<String, dynamic> map = await _request(
      'POST',
      '/api/channels',
      token: token,
      body: <String, dynamic>{'name': name, 'kind': kind, 'description': description},
    );
    return _channelOrThrow(map);
  }

  Future<ChatChannel> join(String token, String channelId) async {
    return _channelOrThrow(await _request('POST', '/api/channels/$channelId/join', token: token));
  }

  Future<void> leave(String token, String channelId) async {
    await _request('POST', '/api/channels/$channelId/leave', token: token);
  }

  Future<ChatChannel> addMember(String token, String channelId, String username) async {
    final Map<String, dynamic> map = await _request(
      'POST',
      '/api/channels/$channelId/members',
      token: token,
      body: <String, dynamic>{'username': username},
    );
    return _channelOrThrow(map);
  }

  Future<ChatChannel> removeMember(String token, String channelId, String userId) async {
    final Map<String, dynamic> map = await _request(
      'POST',
      '/api/channels/$channelId/remove-member',
      token: token,
      body: <String, dynamic>{'userId': userId},
    );
    return _channelOrThrow(map);
  }

  Future<ChatChannel> openDm(String token, String username) async {
    final Map<String, dynamic> map = await _request(
      'POST',
      '/api/dm',
      token: token,
      body: <String, dynamic>{'username': username},
    );
    return _channelOrThrow(map);
  }

  Future<List<ChatMessage>> messages(String token, String channelId) async {
    final Map<String, dynamic> map = await _request('GET', '/api/channels/$channelId/messages', token: token);
    return _parseList(map['messages'], ChatMessage.fromJson);
  }

  Future<ChatMessage> postMessage(String token, String channelId, String text, ChatBookCard? book) async {
    final Map<String, dynamic> map = await _request(
      'POST',
      '/api/channels/$channelId/messages',
      token: token,
      body: <String, dynamic>{'text': text, 'book': book?.toJson()},
    );
    final ChatMessage? message = ChatMessage.fromJson(map['message']);
    if (message == null) throw const ChatException('The server sent an invalid message.');
    return message;
  }

  Future<List<ChatUser>> searchUsers(String token, String query) async {
    final Map<String, dynamic> map = await _request('GET', '/api/users', token: token, query: <String, String>{'q': query});
    return _parseList(map['users'], ChatUser.fromJson);
  }

  Future<List<ChatUser>> blocks(String token) async {
    final Map<String, dynamic> map = await _request('GET', '/api/blocks', token: token);
    return _parseList(map['users'], ChatUser.fromJson);
  }

  Future<void> block(String token, String userId) async {
    await _request('POST', '/api/blocks', token: token, body: <String, dynamic>{'userId': userId});
  }

  Future<void> unblock(String token, String userId) async {
    await _request('DELETE', '/api/blocks/$userId', token: token);
  }

  Future<void> report(String token, {String? messageId, String? userId, String? channelId, required String reason}) async {
    await _request(
      'POST',
      '/api/reports',
      token: token,
      body: <String, dynamic>{
        'messageId': messageId,
        'userId': userId,
        'channelId': channelId,
        'reason': reason,
      },
    );
  }

  void close() => _client.close();

  ChatChannel _channelOrThrow(Map<String, dynamic> map) {
    final ChatChannel? channel = ChatChannel.fromJson(map['channel']);
    if (channel == null) throw const ChatException('The server sent an invalid channel.');
    return channel;
  }

  List<T> _parseList<T>(Object? raw, T? Function(Object?) parser) {
    if (raw is! List) return <T>[];
    return <T>[for (final Object? entry in raw) if (parser(entry) case final T value) value];
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    String? token,
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    try {
      final http.Request request = http.Request(method, _uri(path, query));
      if (token != null) request.headers['authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['content-type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final http.StreamedResponse streamed = await _client.send(request).timeout(const Duration(seconds: 25));
      final http.Response response = await http.Response.fromStream(streamed);
      return _decode(response);
    } on SocketException {
      throw const ChatException('You are offline, or the community server cannot be reached.');
    } on TimeoutException {
      throw const ChatException('The community server took too long to answer.');
    } on http.ClientException {
      throw const ChatException('You are offline, or the community server cannot be reached.');
    } on FormatException {
      throw const ChatException('The community server sent an invalid answer.');
    }
  }

  Uri _uri(String path, Map<String, String>? query) {
    final String base = baseUrl.trim().replaceAll(RegExp(r'/$'), '');
    final Uri uri = Uri.parse('$base$path');
    return query == null || query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  Map<String, dynamic> _decode(http.Response response) {
    Object? decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      decoded = null;
    }
    final Map<String, dynamic> map = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final String message = map['error'] is String ? map['error'] as String : 'Server error (${response.statusCode}).';
      throw ChatException(message, statusCode: response.statusCode);
    }
    return map;
  }
}
