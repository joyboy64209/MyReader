import 'dart:convert';
import 'dart:io';

import 'package:myreader/features/updates/domain/app_release.dart';

/// Reads the latest published GitHub release for MyReader.
class ReleaseChecker {
  const ReleaseChecker({this.owner = 'joyboy64209', this.repo = 'MyReader'});

  final String owner;
  final String repo;

  /// Returns the latest release, or null when offline or on any error.
  Future<AppRelease?> latestRelease() async {
    final HttpClient client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final Uri uri = Uri.parse('https://api.github.com/repos/$owner/$repo/releases/latest');
      final HttpClientRequest request = await client.getUrl(uri);
      request.headers.set('Accept', 'application/vnd.github+json');
      request.headers.set('User-Agent', 'MyReader');
      final HttpClientResponse response = await request.close().timeout(const Duration(seconds: 12));
      if (response.statusCode != HttpStatus.ok) return null;
      final String body = await response.transform(utf8.decoder).join();
      return parseLatestRelease(jsonDecode(body));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}

/// Turns the GitHub release JSON into an [AppRelease].
AppRelease? parseLatestRelease(Object? json) {
  if (json is! Map<String, dynamic>) return null;
  final String tag = (json['tag_name'] as String? ?? '').trim();
  if (tag.isEmpty) return null;
  final String version = tag.replaceFirst(RegExp(r'^[vV]'), '');
  final String pageUrl = json['html_url'] as String? ?? 'https://github.com/joyboy64209/MyReader/releases';
  final String? notes = (json['body'] as String?)?.trim();
  return AppRelease(version: version, pageUrl: pageUrl, apkUrl: _apkUrl(json['assets']), notes: notes);
}

String? _apkUrl(Object? assets) {
  if (assets is! List) return null;
  String? fallback;
  for (final Object? asset in assets) {
    if (asset is! Map<String, dynamic>) continue;
    final String name = asset['name'] as String? ?? '';
    final String url = asset['browser_download_url'] as String? ?? '';
    if (!name.toLowerCase().endsWith('.apk') || url.isEmpty) continue;
    if (name == 'app-release.apk') return url;
    fallback ??= url;
  }
  return fallback;
}
