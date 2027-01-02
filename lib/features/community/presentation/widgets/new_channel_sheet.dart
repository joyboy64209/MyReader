import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/community/data/chat_api.dart';
import 'package:myreader/features/community/domain/chat_models.dart';
import 'package:myreader/features/community/presentation/community_controller.dart';

/// Opens the form that creates a public channel or a private group.
Future<ChatChannel?> showNewChannelSheet(BuildContext context) {
  return showModalBottomSheet<ChatChannel>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => const NewChannelSheet(),
  );
}

class NewChannelSheet extends ConsumerStatefulWidget {
  const NewChannelSheet({super.key});

  @override
  ConsumerState<NewChannelSheet> createState() => _NewChannelSheetState();
}

class _NewChannelSheetState extends ConsumerState<NewChannelSheet> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  ChannelKind _kind = ChannelKind.public;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New channel', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ..._fields(),
            if (_error != null) _errorText(),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('create_channel_button'),
              onPressed: _busy ? null : _create,
              icon: const Icon(Icons.add_rounded),
              label: Text(_busy ? 'Creating…' : 'Create'),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _fields() {
    return <Widget>[
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
      const SizedBox(height: 10),
      TextField(controller: _description, decoration: const InputDecoration(labelText: 'Description (optional)')),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(label: const Text('Public channel'), selected: _kind == ChannelKind.public, onSelected: (_) => setState(() => _kind = ChannelKind.public)),
          ChoiceChip(label: const Text('Private group'), selected: _kind == ChannelKind.group, onSelected: (_) => setState(() => _kind = ChannelKind.group)),
        ],
      ),
    ];
  }

  Widget _errorText() => Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error));

  Future<void> _create() async {
    if (_name.text.trim().length < 2) {
      setState(() => _error = 'Enter a name with 2 or more characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ChatChannel channel = await ref.read(communityProvider.notifier).createChannel(
            name: _name.text.trim(),
            kind: _kind.name,
            description: _description.text.trim(),
          );
      if (mounted) Navigator.of(context).pop(channel);
    } on ChatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
