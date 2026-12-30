import 'package:flutter/services.dart';

/// What the app keeps on the device goes through here first.
///
/// The encryption key is generated inside the Android Keystore and never
/// leaves it, so it is not in the APK and a copied data folder is useless.
/// Where there is no platform keystore (widget tests, desktop), the value is
/// stored as it was, which is why nothing here is used to hold a secret in a
/// test.
class SecureStore {
  static const _channel = MethodChannel('madar/secure');
  static const _prefix = 'enc1:';

  /// Wraps the stored value. Returns it unchanged when the platform cannot
  /// encrypt, so a build without the channel still works.
  static Future<String> seal(String plain) async {
    try {
      final out = await _channel.invokeMethod<String>('encrypt', {'data': plain});
      if (out != null && out.isNotEmpty) return '$_prefix$out';
    } catch (_) {}
    return plain;
  }

  /// Reads a stored value. A value that cannot be decrypted returns null: it
  /// is treated as no state at all, never as readable data.
  static Future<String?> open(String stored) async {
    if (!stored.startsWith(_prefix)) return stored;
    try {
      return await _channel.invokeMethod<String>(
        'decrypt',
        {'data': stored.substring(_prefix.length)},
      );
    } catch (_) {
      return null;
    }
  }

  /// The APK's own signing certificate, for the record in Settings.
  static Future<String> signature() async {
    try {
      return await _channel.invokeMethod<String>('signature') ?? '';
    } catch (_) {
      return '';
    }
  }
}
