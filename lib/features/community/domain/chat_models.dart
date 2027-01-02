import 'package:myreader/features/library/domain/book_item.dart';

/// Kinds of community conversation.
enum ChannelKind { public, group, dm }

/// A user on the community server.
class ChatUser {
  const ChatUser({required this.id, required this.username});

  final String id;
  final String username;

  static ChatUser? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final String id = raw['id'] is String ? raw['id'] as String : '';
    final String username = raw['username'] is String ? raw['username'] as String : '';
    if (id.isEmpty || username.isEmpty) return null;
    return ChatUser(id: id, username: username);
  }
}

/// A conversation: public channel, private group or one-to-one chat.
class ChatChannel {
  const ChatChannel({
    required this.id,
    required this.name,
    required this.kind,
    this.description = '',
    this.ownerId,
    this.peerId,
    this.peerUsername,
    this.memberCount = 0,
    this.joined = false,
    this.members = const <String>[],
    this.memberUsers = const <ChatUser>[],
  });

  final String id;
  final String name;
  final ChannelKind kind;
  final String description;
  final String? ownerId;
  final String? peerId;
  final String? peerUsername;
  final int memberCount;
  final bool joined;
  final List<String> members;
  final List<ChatUser> memberUsers;

  bool get isPublic => kind == ChannelKind.public;

  String get subtitle {
    if (kind == ChannelKind.dm) return 'Direct message';
    final String base = kind == ChannelKind.group ? 'Private group' : 'Public channel';
    return '$base · $memberCount ${memberCount == 1 ? 'member' : 'members'}';
  }

  static ChatChannel? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final String id = raw['id'] is String ? raw['id'] as String : '';
    if (id.isEmpty) return null;
    return ChatChannel(
      id: id,
      name: raw['name'] is String ? raw['name'] as String : 'Conversation',
      kind: _kind(raw['kind']),
      description: raw['description'] is String ? raw['description'] as String : '',
      ownerId: raw['ownerId'] is String ? raw['ownerId'] as String : null,
      peerId: raw['peerId'] is String ? raw['peerId'] as String : null,
      peerUsername: raw['peerUsername'] is String ? raw['peerUsername'] as String : null,
      memberCount: raw['memberCount'] is num ? (raw['memberCount'] as num).toInt() : 0,
      joined: raw['joined'] == true,
      members: raw['members'] is List
          ? (raw['members'] as List<dynamic>).whereType<String>().toList()
          : const <String>[],
      memberUsers: raw['memberUsers'] is List
          ? <ChatUser>[
              for (final Object? entry in raw['memberUsers'] as List<dynamic>)
                if (ChatUser.fromJson(entry) case final ChatUser user) user,
            ]
          : const <ChatUser>[],
    );
  }

  static ChannelKind _kind(Object? raw) {
    for (final ChannelKind kind in ChannelKind.values) {
      if (kind.name == raw) return kind;
    }
    return ChannelKind.public;
  }
}

/// A book card that a user shares in a conversation.
class ChatBookCard {
  const ChatBookCard({
    required this.title,
    this.bookId = '',
    this.author = '',
    this.format = '',
    this.year,
    this.series = '',
    this.sourceName = '',
    this.sourceUrl = '',
    this.description = '',
    this.coverBase64 = '',
  });

  final String bookId;
  final String title;
  final String author;
  final String format;
  final int? year;
  final String series;
  final String sourceName;
  final String sourceUrl;
  final String description;
  final String coverBase64;

  String get authorLabel => author.trim().isEmpty ? 'Unknown author' : author;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'bookId': bookId,
      'title': title,
      'author': author,
      'format': format,
      'year': year,
      'series': series,
      'sourceName': sourceName,
      'sourceUrl': sourceUrl,
      'description': description,
      'coverBase64': coverBase64,
    };
  }

  static ChatBookCard fromBook(BookItem item, {String coverBase64 = ''}) {
    return ChatBookCard(
      bookId: item.id,
      title: item.title,
      author: item.author ?? '',
      format: item.format.label,
      year: item.year,
      series: item.series ?? '',
      sourceName: item.sourceName ?? '',
      sourceUrl: item.sourceUrl ?? '',
      description: item.description ?? '',
      coverBase64: coverBase64,
    );
  }

  static ChatBookCard? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final String title = raw['title'] is String ? raw['title'] as String : '';
    if (title.isEmpty) return null;
    return ChatBookCard(
      bookId: raw['bookId'] is String ? raw['bookId'] as String : '',
      title: title,
      author: raw['author'] is String ? raw['author'] as String : '',
      format: raw['format'] is String ? raw['format'] as String : '',
      year: raw['year'] is num ? (raw['year'] as num).toInt() : null,
      series: raw['series'] is String ? raw['series'] as String : '',
      sourceName: raw['sourceName'] is String ? raw['sourceName'] as String : '',
      sourceUrl: raw['sourceUrl'] is String ? raw['sourceUrl'] as String : '',
      description: raw['description'] is String ? raw['description'] as String : '',
      coverBase64: raw['coverBase64'] is String ? raw['coverBase64'] as String : '',
    );
  }
}

/// One chat message, optionally with a shared book card.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.channelId,
    required this.userId,
    required this.username,
    required this.text,
    required this.createdAt,
    this.book,
  });

  final String id;
  final String channelId;
  final String userId;
  final String username;
  final String text;
  final DateTime createdAt;
  final ChatBookCard? book;

  static ChatMessage? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final String id = raw['id'] is String ? raw['id'] as String : '';
    final String channelId = raw['channelId'] is String ? raw['channelId'] as String : '';
    if (id.isEmpty || channelId.isEmpty) return null;
    return ChatMessage(
      id: id,
      channelId: channelId,
      userId: raw['userId'] is String ? raw['userId'] as String : '',
      username: raw['username'] is String ? raw['username'] as String : 'User',
      text: raw['text'] is String ? raw['text'] as String : '',
      createdAt: DateTime.tryParse(raw['createdAt'] is String ? raw['createdAt'] as String : '') ?? DateTime.now(),
      book: ChatBookCard.fromJson(raw['book']),
    );
  }
}
