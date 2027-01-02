import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// The local profile shown in the app. It never leaves the device.
@immutable
class UserProfile {
  const UserProfile({
    required this.username,
    this.email = '',
    this.photoPath,
    this.passwordHash,
  });

  final String username;
  final String email;
  final String? photoPath;
  final String? passwordHash;

  bool get hasPassword => passwordHash != null && passwordHash!.isNotEmpty;

  bool checkPassword(String password) {
    if (!hasPassword) return true;
    return passwordHash == hashPassword(password, username);
  }

  static String hashPassword(String password, String username) {
    final List<int> bytes = utf8.encode('$username:$password');
    return sha256.convert(bytes).toString();
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      username: (json['username'] as String? ?? '').trim(),
      email: (json['email'] as String? ?? '').trim(),
      photoPath: json['photoPath'] as String?,
      passwordHash: json['passwordHash'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'username': username,
      'email': email,
      'photoPath': photoPath,
      'passwordHash': passwordHash,
    };
  }

  /// True when [identifier] is this profile's username or email, ignoring case.
  bool matches(String identifier) {
    final String value = identifier.trim().toLowerCase();
    if (value == username.toLowerCase()) return true;
    if (email.isNotEmpty && value == email.toLowerCase()) return true;
    return false;
  }
}