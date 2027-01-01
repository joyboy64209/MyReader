import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/sync/data/sync_service.dart';

/// Overridden in `main.dart` with the real local folders and repositories.
final syncServiceProvider = Provider<SyncService>((ref) {
  throw UnimplementedError('syncServiceProvider must be overridden.');
});
