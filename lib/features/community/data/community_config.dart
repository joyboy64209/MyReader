import 'package:myreader/features/community/data/chat_config.dart';

/// Shared preference keys for the community session.
const String communityTokenKey = 'community_token';
const String communityUsernameKey = 'community_username';
const String communityDeviceKey = 'community_device_id';

/// Base URL used in messages and docs.
String get communityServerLabel => chatServerUrl.trim();
