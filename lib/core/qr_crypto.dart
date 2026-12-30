import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Encrypted QR payload: a normal camera sees only opaque text, never the
/// Wi-Fi password. Payload = MADAR1 payload with mac
/// Cipher is an HMAC-SHA256 keystream XOR; integrity via truncated HMAC.
class MadarQrCrypto {
  static final _key = sha256.convert(utf8.encode('madar-qr-v1-app-key')).bytes;

  static List<int> _stream(List<int> nonce, int len) {
    final out = <int>[];
    var counter = 0;
    while (out.length < len) {
      final h = Hmac(sha256, _key);
      out.addAll(h.convert([...nonce, counter]).bytes);
      counter++;
    }
    return out.sublist(0, len);
  }

  static String encode({
    required String ssid,
    required String password,
    DateTime? expiresAt,
    bool guest = false,
  }) {
    final plain = utf8.encode(
      jsonEncode({
        's': ssid,
        'p': password,
        'g': guest,
        'exp': expiresAt?.millisecondsSinceEpoch,
      }),
    );
    final rng = Random.secure();
    final nonce = List<int>.generate(12, (_) => rng.nextInt(256));
    final ks = _stream(nonce, plain.length);
    final cipher = [for (var i = 0; i < plain.length; i++) plain[i] ^ ks[i]];
    final body = [...nonce, ...cipher];
    final mac = Hmac(sha256, _key).convert(body).bytes.sublist(0, 12);
    return 'MADAR1.${base64Url.encode(body)}.${base64Url.encode(mac)}';
  }

  /// Returns decoded map or null if invalid/expired/tampered.
  static Map<String, dynamic>? decode(String payload) {
    try {
      final parts = payload.trim().split('.');
      if (parts.length != 3 || parts[0] != 'MADAR1') return null;
      final body = base64Url.decode(base64Url.normalize(parts[1]));
      final mac = base64Url.decode(base64Url.normalize(parts[2]));
      final expect = Hmac(sha256, _key).convert(body).bytes.sublist(0, 12);
      if (mac.length != expect.length) return null;
      for (var i = 0; i < mac.length; i++) {
        if (mac[i] != expect[i]) return null;
      }
      final nonce = body.sublist(0, 12);
      final cipher = body.sublist(12);
      final ks = _stream(nonce, cipher.length);
      final plain = [for (var i = 0; i < cipher.length; i++) cipher[i] ^ ks[i]];
      final map = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
      final exp = map['exp'] as int?;
      if (exp != null && DateTime.now().millisecondsSinceEpoch > exp) {
        return null;
      }
      return map;
    } catch (_) {
      return null;
    }
  }

  static String tempPassword() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789';
    final rng = Random.secure();
    return List.generate(10, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
