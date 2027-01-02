/// Base URL of the community chat server, for example https://chat.example.org.
/// Set at build time with --dart-define=CHAT_SERVER_URL=...
const String chatServerUrl = String.fromEnvironment('CHAT_SERVER_URL');

/// True when the app was built with a community server address.
bool get isChatConfigured => chatServerUrl.trim().isNotEmpty;

/// WebSocket address that matches [chatServerUrl].
String chatSocketUrl(String token) {
  final Uri uri = Uri.parse(chatServerUrl.trim());
  final String scheme = uri.scheme == 'https' ? 'wss' : 'ws';
  return uri.replace(scheme: scheme, path: '${uri.path.replaceAll(RegExp(r'/$'), '')}/ws', queryParameters: <String, String>{'token': token}).toString();
}
