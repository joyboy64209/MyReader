import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:myreader/features/updates/data/release_checker.dart';
import 'package:myreader/features/updates/domain/app_release.dart';

/// Finds a newer published release for the installed app version.
abstract interface class UpdateService {
  Future<UpdateOffer?> check();
}

class GitHubUpdateService implements UpdateService {
  const GitHubUpdateService(this._checker);

  final ReleaseChecker _checker;

  @override
  Future<UpdateOffer?> check() async {
    final String currentVersion = (await PackageInfo.fromPlatform()).version;
    final AppRelease? release = await _checker.latestRelease();
    if (release == null) return null;
    if (release.apkUrl == null || release.apkUrl!.isEmpty) return null;
    if (compareAppVersions(release.version, currentVersion) <= 0) return null;
    return UpdateOffer(currentVersion: currentVersion, release: release);
  }
}

final releaseCheckerProvider = Provider<ReleaseChecker>((ref) => const ReleaseChecker());

final updateServiceProvider = Provider<UpdateService>((ref) {
  return GitHubUpdateService(ref.watch(releaseCheckerProvider));
});

final updateOfferProvider = FutureProvider<UpdateOffer?>((ref) {
  return ref.watch(updateServiceProvider).check();
});
