import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Progress of the current library import, or null when nothing is importing.
class ImportProgress {
  const ImportProgress({required this.total, required this.done, this.currentName = ''});

  final int total;
  final int done;
  final String currentName;

  int get percent => total <= 0 ? 0 : ((done / total) * 100).round().clamp(0, 100);
}

class ImportProgressNotifier extends Notifier<ImportProgress?> {
  @override
  ImportProgress? build() => null;

  void start(int total) {
    state = ImportProgress(total: total, done: 0);
  }

  void advance(String name) {
    final ImportProgress? current = state;
    if (current == null) return;
    state = ImportProgress(total: current.total, done: current.done + 1, currentName: name);
  }

  void finish() {
    state = null;
  }
}

final importProgressProvider =
    NotifierProvider<ImportProgressNotifier, ImportProgress?>(ImportProgressNotifier.new);
