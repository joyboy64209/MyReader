import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:myreader/features/community/data/chat_api.dart';
import 'package:myreader/features/community/domain/chat_models.dart';
import 'package:myreader/features/community/presentation/community_controller.dart';

import '../../helpers/test_helpers.dart';

const String _base = 'https://chat.example.org';

void main() {
  test('chat session and channel list parse from the server', _sessionFlow);
  test('chat messages keep their book cards', _messagesFlow);
  test('posting a message sends its book card', _postMessageFlow);
  test('chat API shows the server error text and status', _errorsFlow);
  test('chat models map book cards and direct messages', _modelFlow);
}

Future<void> _sessionFlow() async {
  final MockClient mock = MockClient((http.Request request) async {
    if (request.url.path == '/api/session') {
      final Map<String, dynamic> body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['username'], 'reader');
      expect(body['deviceId'], 'abcdefgh');
      return http.Response(jsonEncode(<String, dynamic>{
        'token': 'tok',
        'user': <String, dynamic>{'id': 'u1', 'username': 'reader'},
      }), 200);
    }
    return http.Response(jsonEncode(<String, dynamic>{
      'channels': <Map<String, dynamic>>[
        <String, dynamic>{'id': 'c1', 'name': 'General', 'kind': 'public', 'memberCount': 3, 'joined': true},
      ],
    }), 200);
  });
  final ChatApi api = ChatApi(baseUrl: _base, client: mock);
  final ChatSession session = await api.createSession(username: 'reader', deviceId: 'abcdefgh');
  expect(session.token, 'tok');
  expect(session.user.username, 'reader');
  final List<ChatChannel> channels = await api.channels('tok');
  expect(channels.single.name, 'General');
  expect(channels.single.subtitle, 'Public channel · 3 members');
  api.close();
}

Future<void> _messagesFlow() async {
  final MockClient mock = MockClient((http.Request request) async {
    return http.Response(jsonEncode(<String, dynamic>{
      'messages': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'm1',
          'channelId': 'c1',
          'userId': 'u1',
          'username': 'reader',
          'text': 'Hi',
          'createdAt': '2027-01-02T10:00:00Z',
          'book': <String, dynamic>{'title': 'Dune', 'author': 'Frank Herbert', 'format': 'EPUB'},
        },
      ],
    }), 200);
  });
  final ChatApi api = ChatApi(baseUrl: _base, client: mock);
  final List<ChatMessage> messages = await api.messages('tok', 'c1');
  expect(messages.single.text, 'Hi');
  expect(messages.single.book?.title, 'Dune');
  api.close();
}

Future<void> _postMessageFlow() async {
  final MockClient mock = MockClient((http.Request request) async {
    final Map<String, dynamic> body = jsonDecode(request.body) as Map<String, dynamic>;
    expect((body['book'] as Map<String, dynamic>)['title'], 'Dune');
    return http.Response(jsonEncode(<String, dynamic>{
      'message': <String, dynamic>{
        'id': 'm2',
        'channelId': 'c1',
        'userId': 'u1',
        'username': 'reader',
        'text': '',
        'createdAt': '2027-01-02T10:01:00Z',
        'book': body['book'],
      },
    }), 200);
  });
  final ChatApi api = ChatApi(baseUrl: _base, client: mock);
  final ChatMessage sent = await api.postMessage(
    'tok',
    'c1',
    '',
    const ChatBookCard(title: 'Dune', author: 'Frank Herbert', format: 'EPUB'),
  );
  expect(sent.book?.authorLabel, 'Frank Herbert');
  api.close();
}

Future<void> _errorsFlow() async {
  final MockClient mock = MockClient((http.Request request) async {
    return http.Response(jsonEncode(<String, dynamic>{'error': 'Username is taken.'}), 409);
  });
  final ChatApi api = ChatApi(baseUrl: _base, client: mock);
  await expectLater(
    api.createSession(username: 'reader', deviceId: 'abcdefgh'),
    throwsA(isA<ChatException>()
        .having((ChatException e) => e.message, 'message', 'Username is taken.')
        .having((ChatException e) => e.statusCode, 'statusCode', 409)),
  );
  api.close();
}

void _modelFlow() {
  final ChatBookCard card = ChatBookCard.fromBook(
    makeBook(title: 'Dune', author: 'Frank Herbert').copyWith(
      sourceName: 'Project Gutenberg',
      sourceUrl: 'https://example.org/dune',
    ),
  );
  expect(card.title, 'Dune');
  expect(card.authorLabel, 'Frank Herbert');
  expect(card.sourceName, 'Project Gutenberg');
  final ChatBookCard? parsed = ChatBookCard.fromJson(card.toJson());
  expect(parsed?.sourceUrl, 'https://example.org/dune');
  final ChatChannel channel = ChatChannel.fromJson(<String, dynamic>{'id': 'c1', 'name': 'Direct', 'kind': 'dm', 'memberCount': 2})!;
  expect(channel.subtitle, 'Direct message');
  const CommunityState state = CommunityState(blocked: <ChatUser>[ChatUser(id: 'u2', username: 'bad')]);
  expect(state.isBlocked('u2'), isTrue);
  expect(state.isBlocked('u1'), isFalse);
}
