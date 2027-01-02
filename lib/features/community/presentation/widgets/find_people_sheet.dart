import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/community/data/chat_api.dart';
import 'package:myreader/features/community/domain/chat_models.dart';
import 'package:myreader/features/community/presentation/community_controller.dart';

/// Opens a user search. Returns the direct-message channel when one is opened.
Future<ChatChannel?> showFindPeopleSheet(BuildContext context) {
  return showModalBottomSheet<ChatChannel>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => const FindPeopleSheet(),
  );
}

class FindPeopleSheet extends ConsumerStatefulWidget {
  const FindPeopleSheet({super.key});

  @override
  ConsumerState<FindPeopleSheet> createState() => _FindPeopleSheetState();
}

class _FindPeopleSheetState extends ConsumerState<FindPeopleSheet> {
  final TextEditingController _query = TextEditingController();
  Timer? _debounce;
  List<ChatUser> _users = const <ChatUser>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: 460,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('Find people', style: Theme.of(context).textTheme.titleLarge),
              ),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _field()),
              const SizedBox(height: 6),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field() {
    return TextField(
      key: const Key('people_search_field'),
      controller: _query,
      onChanged: _onChanged,
      decoration: const InputDecoration(
        hintText: 'Search usernames',
        prefixIcon: Icon(Icons.search_rounded, size: 20),
        isDense: true,
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_error!)));
    if (_users.isEmpty) return const Center(child: Text('No users found.'));
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _users.length,
      itemBuilder: (BuildContext context, int index) => _tile(_users[index]),
    );
  }

  Widget _tile(ChatUser user) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Text(user.username.isEmpty ? '?' : user.username[0].toUpperCase())),
      title: Text(user.username),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(onPressed: () => _message(user), child: const Text('Message')),
          IconButton(tooltip: 'Block user', icon: const Icon(Icons.block_rounded), onPressed: () => _block(user)),
        ],
      ),
    );
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _search);
  }

  Future<void> _search() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<ChatUser> users = await ref.read(communityProvider.notifier).findUsers(_query.text.trim());
      if (mounted) setState(() => _users = users);
    } on ChatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _message(ChatUser user) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final ChatChannel channel = await ref.read(communityProvider.notifier).openDm(user.username);
      if (mounted) Navigator.of(context).pop(channel);
    } on ChatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _block(ChatUser user) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(communityProvider.notifier).blockUser(user.id);
      if (mounted) setState(() => _users = _users.where((ChatUser u) => u.id != user.id).toList());
      messenger.showSnackBar(SnackBar(content: Text('Blocked ${user.username}.')));
    } on ChatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
