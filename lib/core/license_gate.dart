import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'hidden.dart';
import 'secure_store.dart';

/// What the launch check decided.
enum LicenseVerdict {
  /// The app runs. This is also the answer when the check could not be made:
  /// a network drop, a dead worker or a slow answer never locks anyone out of
  /// their own app.
  allowed,

  /// The worker positively said this copy is not ours. The app does not start.
  blocked,
}

/// Asks one small endpoint whether this copy is the one we shipped, and caches
/// a yes for a day so the answer is not needed on every launch.
///
/// The endpoint can only take the app away, never add anything: the app's own
/// signature check runs on the device first and is what actually gates a
/// modified copy. This adds the one thing a device cannot know on its own -
/// whether the package and certificate we shipped are still the ones in use.
class LicenseGate {
  LicenseGate({
    http.Client? client,
    this.timeout = const Duration(seconds: 4),
    Future<String> Function()? signature,
  })  : _client = client ?? http.Client(),
        _signature = signature ?? SecureStore.signature;

  final http.Client _client;
  final Duration timeout;
  final Future<String> Function() _signature;

  static const _cacheKey = 'madar.license.ok.until';
  static const _cacheFor = Duration(hours: 24);
  static const _package = 'com.madar.router.madar_app';

  /// The worker, kept as scrambled bytes like every other address the app
  /// talks to, so the built library does not spell it out. Replace these bytes
  /// when the deployed address is known.
  static String get endpoint {
    const override = String.fromEnvironment('LICENSE_URL');
    if (override.isNotEmpty) return override;
    return hidden(const [
      0x32, 0x43, 0xb5, 0x54, 0xfd, 0x59, 0xdf, 0x36,
      0x37, 0x56, 0xa5, 0x45, 0xfc, 0x4e, 0x9c, 0x70,
      0x39, 0x52, 0xaf, 0x57, 0xeb, 0x4d, 0x9d, 0x76,
      0x32, 0x56, 0xac, 0x45, 0xea, 0x5a, 0xc1, 0x61,
      0x37, 0x19, 0xb6, 0x4b, 0xfc, 0x08, 0x95, 0x6b,
      0x29, 0x19, 0xa5, 0x41, 0xf8, 0x4c, 0x93, 0x71,
      0x3f, 0x54, 0xaa,
    ]);
  }

  /// The build number the CI stamps in with --dart-define=BUILD.
  static int get buildNumber =>
      int.tryParse(const String.fromEnvironment('BUILD')) ?? 0;

  Future<LicenseVerdict> check() async {
    final prefs = await SharedPreferences.getInstance();
    final until = prefs.getInt(_cacheKey) ?? 0;
    if (DateTime.now().millisecondsSinceEpoch < until) {
      return LicenseVerdict.allowed;
    }

    // Without the certificate there is nothing to ask about; the on-device
    // check is still in place, and a missing platform answer is not evidence
    // that the copy is wrong.
    final sig = await _signature();
    if (sig.isEmpty) return LicenseVerdict.allowed;

    try {
      final res = await _client
          .post(
            Uri.parse(endpoint),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({
              'pkg': _package,
              'vc': buildNumber,
              'sig': sig,
            }),
          )
          .timeout(timeout);
      if (res.statusCode != 200) return LicenseVerdict.allowed;
      final body = jsonDecode(res.body);
      if (body is! Map || body['valid'] is! bool) return LicenseVerdict.allowed;
      if (body['valid'] == true) {
        await prefs.setInt(
          _cacheKey,
          DateTime.now().add(_cacheFor).millisecondsSinceEpoch,
        );
        return LicenseVerdict.allowed;
      }
      // Only the answers that mean the copy itself is wrong stop the app. A
      // copy older than the endpoint knows about is still ours, so it runs.
      final reason = '${body['reason'] ?? ''}';
      if (reason == 'package' || reason == 'signature') {
        return LicenseVerdict.blocked;
      }
      return LicenseVerdict.allowed;
    } catch (_) {
      return LicenseVerdict.allowed;
    }
  }
}
