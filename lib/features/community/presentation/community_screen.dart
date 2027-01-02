import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/community/data/chat_api.dart';
import 'package:myreader/features/community/domain/chat_models.dart';
import 'package:myreader/features/community/presentation/community_controller.dart';
import 'package:myreader/features/community/presentation/widgets/blocked_users_sheet.dart';
import 'package:myreader/features/community/presentation/widgets/community_connect_view.dart';
import 'package:myreader/features/community/presentation/widgets/find_people_sheet.dart';
import 'package:myreader/features/community/presentation/widgets/new_channel_sheet.dart';
import 'package:myreader/features/community/presentation/widgets/offline_banner.dart';

/// Community tab: conversations, public channels and user discovery.
class CommunityScreen extends ConsumerWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommunityState state = ref.watch(communityProvider);
    final CommunityNotifier notifier = ref.read(communityProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community'),
        actions: [
          if (state.hasSession)
            IconButton(
              key: const Key('blocked_users_button'),
              tooltip: 'Blocked users',
              icon: const Icon(Icons.block_rounded),
              onPressed: () => showBlockedUsersSheet(context),
            ),
          if (state.hasSession)
            IconButton(
              key: const Key('community_refresh_button'),
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: notifier.retry,
            ),
        ],
      ),
      body: _body(context, ref, state),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, CommunityState state) {
    if (!state.configured) return const _NotConfiguredView();
    if (!state.hasSession) {
      if (state.loading) return const LoadingStateView(message: 'Connecting to Community…');
      return CommunityConnectView(state: state);
    }
    if (state.loading && state.channels.isEmpty) return const LoadingStateView(message: 'Loading conversations…');
    if (state.channels.isEmpty && state.error != null && !state.connected) {
      return ErrorStateView(
        title: 'Community is offline',
        message: state.error!,
        onRetry: ref.read(communityProvider.notifier).retry,
      );
    }
    return _ChannelList(state: state);
  }
}

class _NotConfiguredView extends StatelessWidget {
  const _NotConfiguredView();

  @override
  Widget build(BuildContext context) {
    return const EmptyStateView(
      icon: Icons.forum_outlined,
      title: 'Community is not set up',
      message: 'This build has no community server address.\n'
          'To turn on chat, build the app with:\n'
          '--dart-define=CHAT_SERVER_URL=https://your-chat-server.example\n'
          'See docs/COMMUNITY.md for the server steps.\n'
          'Your library, reader and notes work without it.',
    );
  }
}

class _ChannelList extends ConsumerWidget {
  const _ChannelList({required this.state});

  final CommunityState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommunityNotifier notifier = ref.read(communityProvider.notifier);
    final List<ChatChannel> conversations = _conversations(state);
    final List<ChatChannel> discover = _discover(state);
    return Column(
      children: [
        if (!state.connected) OfflineBanner(onRetry: notifier.retry),
        Expanded(
          child: RefreshIndicator(
            onRefresh: notifier.refreshChannels,
            child: _channelList(notifier, conversations, discover),
          ),
        ),
      ],
    );
  }

  List<ChatChannel> _conversations(CommunityState state) {
    return <ChatChannel>[
      for (final ChatChannel c in state.channels)
        if (c.kind != ChannelKind.public || c.joined) c,
    ];
  }

  List<ChatChannel> _discover(CommunityState state) {
    return <ChatChannel>[
      for (final ChatChannel c in state.channels)
        if (c.isPublic && !c.joined) c,
    ];
  }

  Widget _channelList(
    CommunityNotifier notifier,
    List<ChatChannel> conversations,
    List<ChatChannel> discover,
  ) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 96),
      children: _channelItems(conversations, discover),
    );
  }

  List<Widget> _channelItems(
    List<ChatChannel> conversations,
    List<ChatChannel> discover,
  ) {
    return <Widget>[
      const _ActionsRow(),
      if (conversations.isEmpty && discover.isEmpty) const _NoConversations(),
      if (conversations.isNotEmpty) ...<Widget>[
        const _Heading('Your conversations'),
        for (final ChatChannel channel in conversations) _ConversationTile(channel: channel),
      ],
      if (discover.isNotEmpty) ...<Widget>[
        const _Heading('Public channels'),
        for (final ChatChannel channel in discover) _PublicChannelTile(channel: channel),
      ],
    ];
  }
}

class _ActionsRow extends ConsumerWidget {
  const _ActionsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.tonalIcon(
            key: const Key('new_channel_button'),
            onPressed: () => _newChannel(context),
            icon: const Icon(Icons.add_comment_outlined),
            label: const Text('New channel'),
          ),
          OutlinedButton.icon(
            key: const Key('find_people_button'),
            onPressed: () => _findPeople(context),
            icon: const Icon(Icons.people_outline_rounded),
            label: const Text('Find people'),
          ),
        ],
      ),
    );
  }

  Future<void> _newChannel(BuildContext context) async {
    final ChatChannel? channel = await showNewChannelSheet(context);
    if (channel != null && context.mounted) unawaited(context.push('/community/chat/${channel.id}'));
  }

  Future<void> _findPeople(BuildContext context) async {
    final ChatChannel? channel = await showFindPeopleSheet(context);
    if (channel != null && context.mounted) unawaited(context.push('/community/chat/${channel.id}'));
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.channel});

  final ChatChannel channel;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey<String>('channel_${channel.id}'),
      leading: Icon(_icon()),
      title: Text(channel.kind == ChannelKind.dm ? (channel.peerUsername ?? channel.name) : channel.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(channel.description.isEmpty ? channel.subtitle : '${channel.subtitle} · ${channel.description}', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => unawaited(context.push('/community/chat/${channel.id}')),
    );
  }

  IconData _icon() {
    if (channel.kind == ChannelKind.dm) return Icons.person_outline_rounded;
    if (channel.kind == ChannelKind.group) return Icons.lock_outline_rounded;
    return Icons.tag_rounded;
  }
}

class _PublicChannelTile extends ConsumerWidget {
  const _PublicChannelTile({required this.channel});

  final ChatChannel channel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      key: ValueKey<String>('public_${channel.id}'),
      leading: const Icon(Icons.tag_rounded),
      title: Text(channel.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(channel.description.isEmpty ? channel.subtitle : '${channel.subtitle} · ${channel.description}', maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: TextButton(
        key: ValueKey<String>('join_${channel.id}'),
        onPressed: () => _join(context, ref),
        child: const Text('Join'),
      ),
    );
  }

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(communityProvider.notifier).joinChannel(channel.id);
      if (context.mounted) unawaited(context.push('/community/chat/${channel.id}'));
    } on ChatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(text, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
    );
  }
}

class _NoConversations extends StatelessWidget {
  const _NoConversations();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        children: [
          Icon(Icons.forum_outlined, size: 48),
          SizedBox(height: 10),
          Text('No conversations yet', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          SizedBox(height: 6),
          Text('Create a channel, join a public channel, or find people to message.', textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
