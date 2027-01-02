import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/auth/presentation/auth_controller.dart';
import 'package:myreader/features/community/data/community_config.dart';
import 'package:myreader/features/community/presentation/community_controller.dart';

/// First-time form: choose a community username for this device.
class CommunityConnectView extends ConsumerStatefulWidget {
  const CommunityConnectView({required this.state, super.key});

  final CommunityState state;

  @override
  ConsumerState<CommunityConnectView> createState() => _CommunityConnectViewState();
}

class _CommunityConnectViewState extends ConsumerState<CommunityConnectView> {
  late final TextEditingController _username;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final String? saved = ref.read(preferencesStoreProvider).getString(communityUsernameKey);
    final String? profileName = ref.read(authProvider).profile?.username;
    _username = TextEditingController(text: (saved == null || saved.isEmpty) ? (profileName ?? '') : saved);
  }

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool busy = widget.state.loading;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _connectChildren(theme, busy),
      ),
    );
  }

  List<Widget> _connectChildren(ThemeData theme, bool busy) {
    return <Widget>[
      Icon(Icons.forum_rounded, size: 60, color: theme.colorScheme.primary),
      const SizedBox(height: 12),
      Text('Join Community', style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
      const SizedBox(height: 8),
      Text(
        'Chat with other MyReader readers across the internet and share book cards.\nServer: $communityServerLabel',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium,
      ),
      const SizedBox(height: 18),
      TextField(
        key: const Key('community_username_field'),
        controller: _username,
        enabled: !busy,
        decoration: const InputDecoration(labelText: 'Community username', helperText: '3 to 24 letters, numbers, dots, dashes or underscores.'),
      ),
      if (_localError != null || widget.state.error != null) _errorText(theme),
      const SizedBox(height: 14),
      FilledButton.icon(
        key: const Key('community_connect_button'),
        onPressed: busy ? null : _connect,
        icon: busying(busy),
        label: Text(busy ? 'Connecting…' : 'Connect'),
      ),
    ];
  }

  Widget busying(bool busy) {
    if (!busy) return const Icon(Icons.login_rounded);
    return const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2));
  }

  Widget _errorText(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        _localError ?? widget.state.error!,
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
      ),
    );
  }

  Future<void> _connect() async {
    final String username = _username.text.trim();
    if (username.isEmpty) {
      setState(() => _localError = 'Enter a username.');
      return;
    }
    setState(() => _localError = null);
    await ref.read(communityProvider.notifier).connect(username);
  }
}
