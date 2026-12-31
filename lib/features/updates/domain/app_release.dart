/// One published release from the project's GitHub releases.
class AppRelease {
  const AppRelease({required this.version, required this.pageUrl, this.apkUrl, this.notes});

  final String version;
  final String pageUrl;
  final String? apkUrl;
  final String? notes;
}

/// A newer release that this app can offer to install.
class UpdateOffer {
  const UpdateOffer({required this.currentVersion, required this.release});

  final String currentVersion;
  final AppRelease release;
}

/// Returns -1, 0 or 1 when [a] is older, equal or newer than [b].
int compareAppVersions(String a, String b) {
  final List<int> left = _versionParts(a);
  final List<int> right = _versionParts(b);
  final int length = left.length > right.length ? left.length : right.length;
  for (var i = 0; i < length; i++) {
    final int l = i < left.length ? left[i] : 0;
    final int r = i < right.length ? right[i] : 0;
    if (l != r) return l < r ? -1 : 1;
  }
  return 0;
}

List<int> _versionParts(String value) {
  final String core = value.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first.split('-').first;
  return <int>[for (final String part in core.split('.')) int.tryParse(part) ?? 0];
}
