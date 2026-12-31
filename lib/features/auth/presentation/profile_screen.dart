import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/auth/data/profile_photo_picker.dart';
import 'package:myreader/features/auth/domain/user_profile.dart';
import 'package:myreader/features/auth/presentation/auth_controller.dart';
import 'package:myreader/features/auth/presentation/widgets/profile_avatar.dart';

/// Shows the local profile and its picture, edit and sign-out actions.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _pickPhoto(WidgetRef ref) async {
    final String? path = await ref.read(profilePhotoPickerProvider).pick();
    if (path == null) return;
    final UserProfile? profile = ref.read(authProvider).profile;
    if (profile == null) return;
    await ref.read(authProvider.notifier).updateProfile(
      UserProfile(username: profile.username, email: profile.email, photoPath: path),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UserProfile? profile = ref.watch(authProvider).profile;
    if (profile == null) return const Scaffold(body: SizedBox.shrink());
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.only(top: 24, bottom: 32),
        children: [
          Center(
            child: _ProfileHeader(profile: profile, onPickPhoto: () => _pickPhoto(ref)),
          ),
          const SizedBox(height: 24),
          _ProfileActions(
            onEdit: () => context.push('/profile/edit'),
            onSignOut: () => ref.read(authProvider.notifier).signOut(),
          ),
        ],
      ),
    );
  }
}

class _ProfileActions extends StatelessWidget {
  const _ProfileActions({required this.onEdit, required this.onSignOut});

  final VoidCallback onEdit;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          key: const Key('profile_edit'),
          leading: const Icon(Icons.edit_outlined),
          title: const Text('Edit name or email'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onEdit,
        ),
        ListTile(
          key: const Key('profile_sign_out'),
          leading: const Icon(Icons.logout_rounded),
          title: const Text('Sign out'),
          subtitle: const Text('You will need a code the next time you open MyReader.'),
          onTap: onSignOut,
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text('Your profile and picture stay on this device.'),
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile, required this.onPickPhoto});

  final UserProfile profile;
  final VoidCallback onPickPhoto;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: [
        ProfileAvatar(photoPath: profile.photoPath, radius: 56),
        const SizedBox(height: 12),
        Text(profile.username, style: theme.textTheme.titleLarge),
        const SizedBox(height: 2),
        Text(profile.email, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('profile_change_photo'),
          onPressed: onPickPhoto,
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Change picture'),
        ),
      ],
    );
  }
}
