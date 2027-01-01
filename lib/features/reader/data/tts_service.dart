import 'dart:io';

import 'package:flutter/services.dart';

/// Text-to-speech through the Android system service (no extra plugin).
class TtsService {
  const TtsService();

  static const MethodChannel _channel = MethodChannel('myreader/tts');

  bool get isSupported => Platform.isAndroid;

  Future<void> speak(String text, {String language = 'en'}) async {
    if (!isSupported || text.trim().isEmpty) return;
    try {
      await _channel.invokeMethod<void>('speak', <String, Object>{'text': text, 'language': language});
    } on MissingPluginException {
      // No native side (tests or previews): keep the reader usable.
    }
  }

  Future<void> stop() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // No native side (tests or previews): keep the reader usable.
    }
  }
}
