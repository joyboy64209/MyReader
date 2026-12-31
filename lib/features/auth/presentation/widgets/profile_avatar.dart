import 'dart:io';

import 'package:flutter/material.dart';

/// Round profile picture, or a person icon when there is no picture.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({required this.photoPath, required this.radius, super.key});

  final String? photoPath;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String? path = photoPath;
    final bool hasPhoto = path != null && File(path).existsSync();
    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.primaryContainer,
      backgroundImage: hasPhoto ? FileImage(File(path)) : null,
      child: hasPhoto
          ? null
          : Icon(Icons.person_rounded, size: radius * 1.1, color: colors.onPrimaryContainer),
    );
  }
}
