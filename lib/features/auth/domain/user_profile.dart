import 'package:flutter/foundation.dart';

/// The local profile shown in the app. It never leaves the device.
@immutable
class UserProfile {
  const UserProfile({required this.username, required this.email, this.photoPath});

  final String username;
  final String email;
  final String? photoPath;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      username: (json['username'] as String? ?? '').trim(),
      email: (json['email'] as String? ?? '').trim(),
      photoPath: json['photoPath'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'username': username,
      'email': email,
      'photoPath': photoPath,
    };
  }

  /// True when [identifier] is this profile's username or email, ignoring case.
  bool matches(String identifier) {
    final String value = identifier.trim().toLowerCase();
    return value == username.toLowerCase() || value == email.toLowerCase();
  }
}
