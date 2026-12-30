import 'package:flutter/services.dart';

/// This phone's own data usage, from Android's own counters.
///
/// Android only exposes usage to an app the user has granted usage access to,
/// and only for the phone the app runs on. It cannot report on anyone else's
/// device, so nothing here is ever shown for another device.
class OwnUsage {
  static const _channel = MethodChannel('madar/usage');

  static Future<bool> hasAccess() async {
    try {
      return await _channel.invokeMethod<bool>('hasAccess') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openSettings() async {
    try {
      await _channel.invokeMethod<bool>('openSettings');
    } catch (_) {}
  }

  /// The phone's own IPv4 on the home network, so its row can be recognised.
  static Future<String> ownIp() async {
    try {
      return await _channel.invokeMethod<String>('ownIp') ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Bytes this app's phone used over Wi-Fi since [since]. Null when Android
  /// has not been given permission to tell us.
  static Future<int?> bytesSince(DateTime since) async {
    try {
      return await _channel.invokeMethod<int>(
        'ownUsage',
        {'since': since.millisecondsSinceEpoch},
      );
    } catch (_) {
      return null;
    }
  }
}
