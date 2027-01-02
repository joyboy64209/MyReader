import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/community/data/chat_api.dart';
import 'package:myreader/features/community/domain/chat_models.dart';
import 'package:myreader/features/community/presentation/community_controller.dart';

/// Shows channel details and lets a group owner add or remove members.
Future<void> showChannelInfoDialog(BuildContext context, ChatChannel channel, CommunityState state) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) => ChannelInfoDialog(channel: channel, state: state),
  );
}

class ChannelInfoDialog extends ConsumerWidget {
  const ChannelInfoDialog({required this.channel, required this.state, super.key});

  final ChatChannel channel;
  final CommunityState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isOwner = channel.kind == ChannelKind.group && channel.ownerId == state.user?.id;
    return AlertDialog(
      title: Text(channel.name),
      content: SizedBox(width: 340, child: _content(context, ref, isOwner)),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
      ],
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, bool isOwner) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (channel.description.isNotEmpty) Text(channel.description),
          const SizedBox(height: 8),
          Text(channel.subtitle),
          if (channel.kind != ChannelKind.dm) ..._members(context, ref, isOwner),
          if (isOwner) _addMemberButton(context, ref),
        ],
      ),
    );
  }

  List<Widget> _members(BuildContext context, WidgetRef ref, bool isOwner) {
    if (channel.memberUsers.isEmpty) {
      return const <Widget>[Padding(padding: EdgeInsets.only(top: 10), child: Text('No members yet.'))];
    }
    return <Widget>[
      const Divider(),
      Text('Members', style: Theme.of(context).textTheme.labelLarge),
      for (final ChatUser user in channel.memberUsers)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.person_outline_rounded, size: 20),
          title: Text(user.username),
          trailing: isOwner && user.id != state.user?.id
              ? IconButton(
                  tooltip: 'Remove member',
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  onPressed: () => _remove(context, ref, user),
                )
              : null,
        ),
    ];
  }

  Widget _addMemberButton(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TextButton.icon(
        key: const Key('add_member_button'),
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add member'),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final String? username = await showDialog<String>(context: context, builder: (BuildContext context) => const _UsernameDialog());
    if (username == null || username.trim().isEmpty || !context.mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(communityProvider.notifier).addMember(channel.id, username.trim());
      messenger.showSnackBar(SnackBar(content: Text('Added $username to the group.')));
    } on ChatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, ChatUser user) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(communityProvider.notifier).removeMember(channel.id, user.id);
      messenger.showSnackBar(SnackBar(content: Text('Removed ${user.username}.')));
    } on ChatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class _UsernameDialog extends StatefulWidget {
  const _UsernameDialog();

  @override
  State<_UsernameDialog> createState() => _UsernameDialogState();
}

class _UsernameDialogState extends State<_UsernameDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add member'),
      content: TextField(controller: _controller, autofocus: true, decoration: const InputDecoration(labelText: 'Username')),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.of(context).pop(_controller.text), child: const Text('Add')),
      ],
    );
  }
}
