import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/community/data/chat_api.dart';
import 'package:myreader/features/community/data/chat_config.dart';
import 'package:myreader/features/community/data/chat_socket.dart';
import 'package:myreader/features/community/data/community_config.dart';
import 'package:myreader/features/community/domain/chat_models.dart';

const Object _unset = Object();

/// Overridden in tests. Null when the build has no CHAT_SERVER_URL.
final chatApiProvider = Provider<ChatApi?>((Ref ref) {
  if (!isChatConfigured) return null;
  final ChatApi api = ChatApi(baseUrl: chatServerUrl.trim());
  ref.onDispose(api.close);
  return api;
});

/// Everything the Community screen and chat screens need.
class CommunityState {
  const CommunityState({
    this.configured = false,
    this.loading = false,
    this.error,
    this.token,
    this.user,
    this.channels = const <ChatChannel>[],
    this.messages = const <String, List<ChatMessage>>{},
    this.loadingChannels = const <String>{},
    this.channelErrors = const <String, String?>{},
    this.blocked = const <ChatUser>[],
    this.connected = false,
  });

  final bool configured;
  final bool loading;
  final String? error;
  final String? token;
  final ChatUser? user;
  final List<ChatChannel> channels;
  final Map<String, List<ChatMessage>> messages;
  final Set<String> loadingChannels;
  final Map<String, String?> channelErrors;
  final List<ChatUser> blocked;
  final bool connected;

  bool get hasSession => (token ?? '').isNotEmpty && user != null;

  bool isBlocked(String userId) => blocked.any((ChatUser user) => user.id == userId);

  ChatChannel? channelById(String id) {
    for (final ChatChannel channel in channels) {
      if (channel.id == id) return channel;
    }
    return null;
  }

  CommunityState copyWith({
    bool? configured,
    bool? loading,
    Object? error = _unset,
    Object? token = _unset,
    Object? user = _unset,
    List<ChatChannel>? channels,
    Map<String, List<ChatMessage>>? messages,
    Set<String>? loadingChannels,
    Map<String, String?>? channelErrors,
    List<ChatUser>? blocked,
    bool? connected,
  }) {
    return CommunityState(
      configured: configured ?? this.configured,
      loading: loading ?? this.loading,
      error: identical(error, _unset) ? this.error : error as String?,
      token: identical(token, _unset) ? this.token : token as String?,
      user: identical(user, _unset) ? this.user : user as ChatUser?,
      channels: channels ?? this.channels,
      messages: messages ?? this.messages,
      loadingChannels: loadingChannels ?? this.loadingChannels,
      channelErrors: channelErrors ?? this.channelErrors,
      blocked: blocked ?? this.blocked,
      connected: connected ?? this.connected,
    );
  }
}

class CommunityNotifier extends Notifier<CommunityState> {
  ChatSocket? _socket;
  StreamSubscription<Map<String, dynamic>>? _socketSub;
  bool _disposed = false;

  @override
  CommunityState build() {
    ref.onDispose(() {
      _disposed = true;
      _disposeSocket();
    });
    final bool configured = isChatConfigured && ref.watch(chatApiProvider) != null;
    if (!configured) return const CommunityState();
    final String? token = ref.watch(preferencesStoreProvider).getString(communityTokenKey);
    if (token != null && token.isNotEmpty) {
      Future<void>.microtask(_resume);
      return CommunityState(configured: true, token: token, loading: true);
    }
    return const CommunityState(configured: true);
  }

  /// Registers or restores this device's username on the community server.
  Future<void> connect(String username) async {
    final ChatApi? api = ref.read(chatApiProvider);
    if (api == null) return;
    state = state.copyWith(loading: true, error: null);
    try {
      final String deviceId = await _deviceId();
      final ChatSession session = await api.createSession(username: username.trim(), deviceId: deviceId);
      await ref.read(preferencesStoreProvider).setString(communityTokenKey, session.token);
      await ref.read(preferencesStoreProvider).setString(communityUsernameKey, username.trim());
      if (_disposed) return;
      state = state.copyWith(
        token: session.token,
        user: session.user,
        loading: false,
        error: null,
        channels: const <ChatChannel>[],
        messages: const <String, List<ChatMessage>>{},
      );
      await _loadChannels();
      await _loadBlocked();
      _openSocket();
    } on ChatException catch (e) {
      if (!_disposed) state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<void> retry() async {
    if (!state.configured) return;
    if (state.token != null && state.user == null) {
      state = state.copyWith(loading: true, error: null);
      await _resume();
      return;
    }
    if (state.user != null) {
      await _loadChannels();
      await _loadBlocked();
      _openSocket();
    }
  }

  Future<void> refreshChannels() => _loadChannels();

  Future<void> loadMessages(String channelId) async {
    final ChatApi? api = ref.read(chatApiProvider);
    final String? token = state.token;
    if (api == null || token == null) return;
    state = state.copyWith(
      loadingChannels: <String>{...state.loadingChannels, channelId},
      channelErrors: <String, String?>{...state.channelErrors, channelId: null},
    );
    try {
      final List<ChatMessage> list = await api.messages(token, channelId);
      if (_disposed) return;
      final Set<String> loading = <String>{...state.loadingChannels}..remove(channelId);
      state = state.copyWith(
        messages: <String, List<ChatMessage>>{...state.messages, channelId: list},
        loadingChannels: loading,
        channelErrors: <String, String?>{...state.channelErrors, channelId: null},
      );
      _socket?.subscribe(channelId);
    } on ChatException catch (e) {
      if (_disposed) return;
      final Set<String> loading = <String>{...state.loadingChannels}..remove(channelId);
      state = state.copyWith(
        loadingChannels: loading,
        channelErrors: <String, String?>{...state.channelErrors, channelId: e.message},
      );
    }
  }

  Future<String?> sendMessage(String channelId, String text, ChatBookCard? book) async {
    final ChatApi? api = ref.read(chatApiProvider);
    final String? token = state.token;
    if (api == null || token == null) return 'Connect to Community first.';
    try {
      final ChatMessage message = await api.postMessage(token, channelId, text.trim(), book);
      _appendMessage(message);
      return null;
    } on ChatException catch (e) {
      return e.message;
    }
  }

  Future<ChatChannel> createChannel({required String name, required String kind, String description = ''}) async {
    final ChatChannel channel = await _api().createChannel(_token(), name: name, kind: kind, description: description);
    if (!_disposed) state = state.copyWith(channels: <ChatChannel>[...state.channels, channel]);
    return channel;
  }

  Future<ChatChannel> joinChannel(String channelId) async {
    final ChatChannel channel = await _api().join(_token(), channelId);
    _upsertChannel(channel);
    return channel;
  }

  Future<void> leaveChannel(String channelId) async {
    await _api().leave(_token(), channelId);
    await _loadChannels();
  }

  Future<ChatChannel> addMember(String channelId, String username) async {
    final ChatChannel channel = await _api().addMember(_token(), channelId, username);
    _upsertChannel(channel);
    return channel;
  }

  Future<ChatChannel> removeMember(String channelId, String userId) async {
    final ChatChannel channel = await _api().removeMember(_token(), channelId, userId);
    _upsertChannel(channel);
    return channel;
  }

  Future<ChatChannel> openDm(String username) async {
    final ChatChannel channel = await _api().openDm(_token(), username);
    _upsertChannel(channel);
    return channel;
  }

  Future<List<ChatUser>> findUsers(String query) {
    return _api().searchUsers(_token(), query);
  }

  Future<void> blockUser(String userId) async {
    await _api().block(_token(), userId);
    await _loadBlocked();
  }

  Future<void> unblockUser(String userId) async {
    await _api().unblock(_token(), userId);
    await _loadBlocked();
  }

  Future<void> report({String? messageId, String? userId, String? channelId, required String reason}) async {
    await _api().report(_token(), messageId: messageId, userId: userId, channelId: channelId, reason: reason);
  }

  Future<void> signOut() async {
    _disposeSocket();
    await ref.read(preferencesStoreProvider).setString(communityTokenKey, '');
    if (!_disposed) {
      state = CommunityState(configured: state.configured, blocked: const <ChatUser>[]);
    }
  }

  Future<void> _resume() async {
    final ChatApi? api = ref.read(chatApiProvider);
    final String? token = state.token;
    if (api == null || token == null) return;
    try {
      final ChatUser user = await api.me(token);
      if (_disposed) return;
      state = state.copyWith(loading: false, user: user, error: null);
      await _loadChannels();
      await _loadBlocked();
      _openSocket();
    } on ChatException catch (e) {
      if (_disposed) return;
      if (e.statusCode == 401) {
        await signOut();
        return;
      }
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<void> _loadChannels() async {
    final ChatApi? api = ref.read(chatApiProvider);
    final String? token = state.token;
    if (api == null || token == null) return;
    try {
      final List<ChatChannel> list = await api.channels(token);
      if (!_disposed) state = state.copyWith(channels: list, error: null);
    } on ChatException catch (e) {
      if (!_disposed && state.channels.isEmpty) state = state.copyWith(error: e.message);
    }
  }

  Future<void> _loadBlocked() async {
    final ChatApi? api = ref.read(chatApiProvider);
    final String? token = state.token;
    if (api == null || token == null) return;
    try {
      final List<ChatUser> list = await api.blocks(token);
      if (!_disposed) state = state.copyWith(blocked: list);
    } on ChatException catch (_) {
      // The block list is a safety extra; channel errors stay visible.
    }
  }

  Future<String> _deviceId() async {
    final PreferencesStore store = ref.read(preferencesStoreProvider);
    final String? existing = store.getString(communityDeviceKey);
    if (existing != null && existing.length >= 8) return existing;
    final Random random = Random.secure();
    final String created = List<String>.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    await store.setString(communityDeviceKey, created);
    return created;
  }

  ChatApi _api() {
    final ChatApi? api = ref.read(chatApiProvider);
    if (api == null) throw const ChatException('Community is not configured.');
    return api;
  }

  String _token() {
    final String? token = state.token;
    if (token == null || token.isEmpty) throw const ChatException('Connect to Community first.');
    return token;
  }

  void _upsertChannel(ChatChannel channel) {
    if (_disposed) return;
    final List<ChatChannel> next = <ChatChannel>[
      for (final ChatChannel item in state.channels)
        if (item.id != channel.id) item,
      channel,
    ];
    state = state.copyWith(channels: next);
  }

  void _appendMessage(ChatMessage message) {
    if (_disposed) return;
    final List<ChatMessage>? existing = state.messages[message.channelId];
    if (existing == null) return;
    if (existing.any((ChatMessage m) => m.id == message.id)) return;
    state = state.copyWith(
      messages: <String, List<ChatMessage>>{
        ...state.messages,
        message.channelId: <ChatMessage>[...existing, message],
      },
    );
  }

  void _openSocket() {
    _disposeSocket();
    final String? token = state.token;
    if (token == null || token.isEmpty) return;
    final ChatSocket socket = ChatSocket(token);
    _socket = socket;
    _socketSub = socket.events.listen(_onSocketEvent);
    unawaited(socket.connect());
  }

  void _onSocketEvent(Map<String, dynamic> event) {
    if (_disposed) return;
    final Object? type = event['type'];
    if (type == 'connected') {
      state = state.copyWith(connected: true);
      for (final String channelId in state.messages.keys) {
        _socket?.subscribe(channelId);
      }
    } else if (type == 'disconnected') {
      state = state.copyWith(connected: false);
    } else if (type == 'message') {
      final ChatMessage? message = ChatMessage.fromJson(event['message']);
      if (message != null) _appendMessage(message);
    }
  }

  void _disposeSocket() {
    _socketSub?.cancel();
    _socketSub = null;
    _socket?.dispose();
    _socket = null;
  }
}

final communityProvider = NotifierProvider<CommunityNotifier, CommunityState>(CommunityNotifier.new);
