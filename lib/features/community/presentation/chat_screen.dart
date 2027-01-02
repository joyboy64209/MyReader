import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/community/data/chat_api.dart';
import 'package:myreader/features/community/domain/chat_models.dart';
import 'package:myreader/features/community/presentation/community_controller.dart';
import 'package:myreader/features/community/presentation/widgets/blocked_users_sheet.dart';
import 'package:myreader/features/community/presentation/widgets/book_picker_sheet.dart';
import 'package:myreader/features/community/presentation/widgets/channel_info_dialog.dart';
import 'package:myreader/features/community/presentation/widgets/chat_composer.dart';
import 'package:myreader/features/community/presentation/widgets/chat_message_bubble.dart';
import 'package:myreader/features/community/presentation/widgets/offline_banner.dart';
import 'package:myreader/features/community/presentation/widgets/report_dialog.dart';
import 'package:myreader/features/library/domain/book_item.dart';

/// One conversation: message history, composer, reports and blocking.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({required this.channelId, super.key});

  final String channelId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  BookItem? _book;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() => ref.read(communityProvider.notifier).loadMessages(widget.channelId);

  @override
  Widget build(BuildContext context) {
    final CommunityState state = ref.watch(communityProvider);
    final ChatChannel? channel = state.channelById(widget.channelId);
    return Scaffold(
      appBar: AppBar(
        title: channel == null ? const Text('Conversation') : _title(channel),
        actions: [if (channel != null) _menu(channel)],
      ),
      body: channel == null ? _missing(context) : _body(state),
    );
  }

  Widget _title(ChatChannel channel) {
    final ThemeData theme = Theme.of(context);
    final String name = channel.kind == ChannelKind.dm ? (channel.peerUsername ?? channel.name) : channel.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
        Text(channel.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall),
      ],
    );
  }

  Widget _menu(ChatChannel channel) {
    return PopupMenuButton<String>(
      key: const Key('chat_menu'),
      onSelected: (String action) => _onMenu(action, channel),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        const PopupMenuItem<String>(value: 'info', child: Text('Channel info')),
        const PopupMenuItem<String>(value: 'blocked', child: Text('Blocked users')),
        if (channel.isPublic && !channel.joined) const PopupMenuItem<String>(value: 'join', child: Text('Join channel')),
        if (channel.kind != ChannelKind.public || channel.joined) const PopupMenuItem<String>(value: 'leave', child: Text('Leave')),
      ],
    );
  }

  void _onMenu(String action, ChatChannel channel) {
    final CommunityState state = ref.read(communityProvider);
    if (action == 'info') showChannelInfoDialog(context, channel, state);
    if (action == 'blocked') showBlockedUsersSheet(context);
    if (action == 'join') _join(channel);
    if (action == 'leave') _confirmLeave(channel);
  }

  Widget _body(CommunityState state) {
    return Column(
      children: [
        if (!state.connected) OfflineBanner(onRetry: ref.read(communityProvider.notifier).retry),
        Expanded(child: _messages(state)),
        ChatComposer(
          controller: _controller,
          selectedBook: _book,
          sending: _sending,
          onPickBook: _pickBook,
          onRemoveBook: () => setState(() => _book = null),
          onSend: _send,
        ),
      ],
    );
  }

  Widget _messages(CommunityState state) {
    final String? error = state.channelErrors[widget.channelId];
    if (state.loadingChannels.contains(widget.channelId)) {
      return const LoadingStateView(message: 'Loading messages…');
    }
    final List<ChatMessage> all = <ChatMessage>[
      for (final ChatMessage m in state.messages[widget.channelId] ?? const <ChatMessage>[])
        if (!state.isBlocked(m.userId)) m,
    ];
    if (all.isEmpty && error != null) {
      return ErrorStateView(title: 'Messages could not load', message: error, onRetry: _load);
    }
    if (all.isEmpty) return const _EmptyChat();
    final List<ChatMessage> newestFirst = all.reversed.toList();
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.all(12),
      itemCount: newestFirst.length,
      itemBuilder: (BuildContext context, int index) => _bubble(state, newestFirst[index]),
    );
  }

  Widget _bubble(CommunityState state, ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ChatMessageBubble(
        message: message,
        isMine: message.userId == state.user?.id,
        onLongPress: () => _messageActions(message),
      ),
    );
  }

  Widget _missing(BuildContext context) {
    return EmptyStateView(
      icon: Icons.chat_bubble_outline_rounded,
      title: 'Conversation not found',
      message: 'It was removed, or you are not a member.',
      actions: [
        FilledButton(onPressed: () => context.go('/community'), child: const Text('Back to Community')),
      ],
    );
  }

  Future<void> _join(ChatChannel channel) async {
    try {
      await ref.read(communityProvider.notifier).joinChannel(channel.id);
      await _load();
    } on ChatException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _confirmLeave(ChatChannel channel) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Leave conversation?'),
        content: const Text('You will stop seeing new messages here. Public channels can be joined again.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Leave')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(communityProvider.notifier).leaveChannel(channel.id);
      if (mounted) context.go('/community');
    } on ChatException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _messageActions(ChatMessage message) async {
    final CommunityState state = ref.read(communityProvider);
    if (message.userId == state.user?.id) {
      await Clipboard.setData(ClipboardData(text: message.text.isEmpty ? (message.book?.title ?? '') : message.text));
      if (mounted) _snack('Copied to clipboard.');
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) => _MessageActionsSheet(
        username: message.username,
        onReport: () {
          Navigator.of(sheetContext).pop();
          _report(message);
        },
        onBlock: () {
          Navigator.of(sheetContext).pop();
          _block(message);
        },
      ),
    );
  }

  Future<void> _report(ChatMessage message) async {
    final String? reason = await showReportDialog(context);
    if (reason == null || !mounted) return;
    try {
      await ref.read(communityProvider.notifier).report(messageId: message.id, channelId: message.channelId, reason: reason);
      _snack('Report sent to the server admin.');
    } on ChatException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _block(ChatMessage message) async {
    try {
      await ref.read(communityProvider.notifier).blockUser(message.userId);
      _snack('Blocked ${message.username}. Their messages are hidden.');
    } on ChatException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _pickBook() async {
    final BookItem? book = await showBookPickerSheet(context);
    if (book != null && mounted) setState(() => _book = book);
  }

  Future<void> _send() async {
    final String text = _controller.text.trim();
    if (text.isEmpty && _book == null) return;
    if (!ref.read(communityProvider).connected) {
      _snack('You are offline. Reconnect to send messages.');
      return;
    }
    setState(() => _sending = true);
    final ChatBookCard? card = _book == null ? null : _bookCard(_book!);
    final String? error = await ref.read(communityProvider.notifier).sendMessage(widget.channelId, text, card);
    if (!mounted) return;
    setState(() => _sending = false);
    if (error != null) {
      _snack(error);
      return;
    }
    _controller.clear();
    setState(() => _book = null);
  }

  ChatBookCard _bookCard(BookItem item) {
    String cover = '';
    final String? path = item.coverPath;
    if (path != null) {
      final File file = File(path);
      if (file.existsSync() && file.lengthSync() <= 400 * 1024) cover = base64Encode(file.readAsBytesSync());
    }
    return ChatBookCard.fromBook(item, coverBase64: cover);
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();

  @override
  Widget build(BuildContext context) {
    return const EmptyStateView(
      icon: Icons.chat_bubble_outline_rounded,
      title: 'No messages yet',
      message: 'Say hello, or share a book card from your shelf.',
    );
  }
}

class _MessageActionsSheet extends StatelessWidget {
  const _MessageActionsSheet({required this.username, required this.onReport, required this.onBlock});

  final String username;
  final VoidCallback onReport;
  final VoidCallback onBlock;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(leading: const Icon(Icons.flag_outlined), title: const Text('Report message'), onTap: onReport),
          ListTile(leading: const Icon(Icons.block_rounded), title: Text('Block $username'), onTap: onBlock),
        ],
      ),
    );
  }
}
