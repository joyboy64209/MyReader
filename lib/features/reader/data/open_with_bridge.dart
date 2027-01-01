import 'dart:io';

import 'package:flutter/services.dart';

/// One file handed to MyReader from another app ("Open with").
class OpenedFile {
  const OpenedFile({required this.name, required this.path});

  final String name;
  final String path;

  static OpenedFile? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final Object? name = raw['name'];
    final Object? path = raw['path'];
    if (name is! String || path is! String) return null;
    return OpenedFile(name: name, path: path);
  }
}

/// Native bridge for Android "Open with" file intents.
class OpenWithBridge {
  const OpenWithBridge();

  static const MethodChannel _channel = MethodChannel('myreader/open_file');

  /// File that started the app, if any.
  Future<OpenedFile?> initialFile() async {
    if (!Platform.isAndroid) return null;
    try {
      return OpenedFile.fromMap(await _channel.invokeMethod<Object?>('getInitialFile'));
    } on MissingPluginException {
      return null;
    }
  }

  /// Files opened while the app is already running.
  void listen(void Function(OpenedFile file) onFile) {
    if (!Platform.isAndroid) return;
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method != 'onOpenFile') return null;
      final OpenedFile? file = OpenedFile.fromMap(call.arguments);
      if (file != null) onFile(file);
      return null;
    });
  }
}
