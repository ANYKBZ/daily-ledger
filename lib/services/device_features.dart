import 'package:flutter/services.dart';

/// Native prompts return false (or null) on cancellation and throw a
/// PlatformException for unavailable functionality and I/O errors.
abstract final class DeviceFeatures {
  static const _channel = MethodChannel('daily_ledger/device_features');

  static Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      throw PlatformException(code: 'unavailable');
    }
  }

  static Future<bool> authenticate(String reason) async =>
      await _invoke<bool>('authenticate', {'reason': reason}) ?? false;

  /// Returns false if the user denied notification permission.
  static Future<bool> setReminder({
    required bool enabled,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async =>
      await _invoke<bool>('setReminder', {
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
        'title': title,
        'body': body,
      }) ??
      false;

  static Future<bool> saveFile(String content, String filename) async =>
      await _invoke<bool>('saveFile', {
        'content': content,
        'filename': filename,
      }) ??
      false;

  /// Only returns UTF-8 text. Validate the schema before restoring any records.
  static Future<String?> pickBackup() => _invoke<String>('pickBackup');
}
