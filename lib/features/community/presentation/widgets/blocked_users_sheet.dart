import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/community/data/chat_api.dart';
import 'package:myreader/features/community/domain/chat_models.dart';
import 'package:myreader/features/community/presentation/community_controller.dart';

/// Opens the list of users the current user blocked.
Future<void> showBlockedUsersSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (BuildContext context) => const BlockedUsersSheet(),
  );
}

class BlockedUsersSheet extends ConsumerWidget {
  const BlockedUsersSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<ChatUser> blocked = ref.watch(communityProvider).blocked;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Blocked users', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('Blocked users cannot send you direct messages, and their messages are hidden.'),
            const SizedBox(height: 8),
            if (blocked.isEmpty) const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('You have not blocked anyone.'),
            ),
            for (final ChatUser user in blocked) _BlockedTile(user: user),
          ],
        ),
      ),
    );
  }
}

class _BlockedTile extends ConsumerWidget {
  const _BlockedTile({required this.user});

  final ChatUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.block_rounded),
      title: Text(user.username),
      trailing: TextButton(onPressed: () => _unblock(context, ref), child: const Text('Unblock')),
    );
  }

  Future<void> _unblock(BuildContext context, WidgetRef ref) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(communityProvider.notifier).unblockUser(user.id);
      messenger.showSnackBar(SnackBar(content: Text('Unblocked ${user.username}.')));
    } on ChatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
