import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/auth/data/profile_photo_picker.dart';
import 'package:myreader/features/auth/domain/user_profile.dart';
import 'package:myreader/features/auth/presentation/auth_controller.dart';
import 'package:myreader/features/auth/presentation/widgets/profile_avatar.dart';

/// Creates a new profile or edits the current one, with an optional picture.
class ProfileFormScreen extends ConsumerStatefulWidget {
  const ProfileFormScreen({required this.editing, super.key});

  final bool editing;

  @override
  ConsumerState<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends ConsumerState<ProfileFormScreen> {
  late final TextEditingController _username;
  late final TextEditingController _email;
  late final TextEditingController _password;
  String? _photoPath;
  bool _remember = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final UserProfile? profile = ref.read(authProvider).profile;
    _username = TextEditingController(text: widget.editing ? profile?.username ?? '' : '');
    _email = TextEditingController(text: widget.editing ? profile?.email ?? '' : '');
    _password = TextEditingController();
    _photoPath = widget.editing ? profile?.photoPath : null;
    _remember = widget.editing ? ref.read(authProvider).rememberDevice : true;
  }

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final String? path = await ref.read(profilePhotoPickerProvider).pick();
    if (path != null && mounted) setState(() => _photoPath = path);
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (widget.editing) {
      await _saveEdit();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final String? validationError = _validateCreate();
    if (validationError != null) {
      setState(() {
        _busy = false;
        _error = validationError;
      });
      return;
    }
    await _createProfile();
  }

  String? _validateCreate() {
    return validateUsername(_username.text) ?? validatePassword(_password.text);
  }

  Future<void> _createProfile() async {
    final String? error = await ref.read(authProvider.notifier).createProfile(
      username: _username.text,
      email: _email.text,
      photoPath: _photoPath,
      password: _password.text,
      remember: _remember,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    context.go('/');
  }

  Future<void> _saveEdit() async {
    final String? usernameError = validateUsername(_username.text);
    final String? emailError = validateEmail(_email.text);
    final String? passwordError = validatePassword(_password.text);
    if (usernameError != null || emailError != null || passwordError != null) {
      setState(() => _error = usernameError ?? emailError ?? passwordError);
      return;
    }
    final UserProfile? profile = ref.read(authProvider).profile;
    if (profile == null) return;
    final UserProfile updated = UserProfile(
      username: _username.text.trim(),
      email: _email.text.trim(),
      photoPath: _photoPath,
    );
    await ref.read(authProvider.notifier).updateProfile(
      updated,
      password: _password.text.trim().isEmpty ? null : _password.text.trim(),
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.editing ? 'Edit profile' : 'Create profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _ProfilePhotoEditor(photoPath: _photoPath, onPick: _pickPhoto, onRemove: () => setState(() => _photoPath = null)),
          const SizedBox(height: 20),
          _ProfileFields(
            username: _username,
            email: _email,
            password: _password,
            remember: _remember,
            busy: _busy,
            showRemember: !widget.editing,
            editing: widget.editing,
            error: _error,
            onRemember: (bool value) => setState(() => _remember = value),
            onSubmit: _submit,
          ),
        ],
      ),
    );
  }
}

class _ProfilePhotoEditor extends StatelessWidget {
  const _ProfilePhotoEditor({required this.photoPath, required this.onPick, required this.onRemove});

  final String? photoPath;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ProfileAvatar(photoPath: photoPath, radius: 52),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              key: const Key('profile_pick_photo'),
              onPressed: onPick,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(photoPath == null ? 'Add picture' : 'Change picture'),
            ),
            if (photoPath != null) TextButton(onPressed: onRemove, child: const Text('Remove')),
          ],
        ),
      ],
    );
  }
}

class _ProfileFields extends StatelessWidget {
  const _ProfileFields({
    required this.username,
    required this.email,
    required this.password,
    required this.remember,
    required this.busy,
    required this.showRemember,
    required this.editing,
    required this.error,
    required this.onRemember,
    required this.onSubmit,
  });

  final TextEditingController username;
  final TextEditingController email;
  final TextEditingController password;
  final bool remember;
  final bool busy;
  final bool showRemember;
  final bool editing;
  final String? error;
  final ValueChanged<bool> onRemember;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CredentialsFields(username: username, email: email, password: password, onSubmit: onSubmit),
        if (showRemember) ...<Widget>[
          const SizedBox(height: 8),
          _ProfileRememberTile(remember: remember, onChanged: onRemember),
        ],
        if (error != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('profile_submit'),
          onPressed: busy ? null : onSubmit,
          child: busy ? const _ButtonSpinner() : Text(editing ? 'Save' : 'Continue'),
        ),
      ],
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2));
  }
}

class _CredentialsFields extends StatelessWidget {
  const _CredentialsFields({required this.username, required this.email, required this.password, required this.onSubmit});

  final TextEditingController username;
  final TextEditingController email;
  final TextEditingController password;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          key: const Key('profile_username'),
          controller: username,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person_outline_rounded)),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('profile_email'),
          controller: email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Email (optional)', prefixIcon: Icon(Icons.mail_outline_rounded)),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('profile_password'),
          controller: password,
          obscureText: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
          decoration: const InputDecoration(labelText: 'Password (optional)', prefixIcon: Icon(Icons.lock_outline_rounded)),
        ),
      ],
    );
  }
}

class _ProfileRememberTile extends StatelessWidget {
  const _ProfileRememberTile({required this.remember, required this.onChanged});

  final bool remember;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      key: const Key('profile_remember_device'),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: remember,
      onChanged: (bool? value) => onChanged(value ?? false),
      title: const Text('Remember this device'),
    );
  }
}