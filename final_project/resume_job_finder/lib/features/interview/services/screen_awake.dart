import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Keeps the screen on during a call. Android stops the microphone of an app
/// whose screen went off.
class ScreenAwake {
  const ScreenAwake._();

  static const _channel = MethodChannel('jobmatch/screen');

  static Future<void> set(bool isOn) async {
    try {
      await _channel.invokeMethod<void>('keepOn', isOn);
    } on MissingPluginException {
      // Only Android has it; the call works without it.
      debugPrint('[Interview] keepOn is not available');
    }
  }
}
