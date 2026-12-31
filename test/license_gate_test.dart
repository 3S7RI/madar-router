import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:madar_app/core/license_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The launch check has one rule that matters more than the rest: it may only
/// stop the app when the endpoint positively says the copy is not ours.
void main() {
  final sig = 'ab' * 32;
  final url = Uri.parse(LicenseGate.endpoint);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<LicenseVerdict> run(
    Future<http.Response> Function(http.Request) answer, {
    String? signature,
  }) =>
      LicenseGate(
        client: MockClient(answer),
        signature: () async => signature ?? sig,
      ).check();

  test('a valid answer lets the app run and is cached', () async {
    var calls = 0;
    final gate = LicenseGate(
      client: MockClient((_) async {
        calls++;
        return http.Response(jsonEncode({'valid': true}), 200);
      }),
      signature: () async => sig,
    );
    expect(await gate.check(), LicenseVerdict.allowed);
    expect(await gate.check(), LicenseVerdict.allowed);
    expect(calls, 1, reason: 'the second launch reads the cache, not the network');
  });

  test('a copy the endpoint does not know is stopped', () async {
    expect(
      await run((_) async =>
          http.Response(jsonEncode({'valid': false, 'reason': 'signature'}), 200)),
      LicenseVerdict.blocked,
    );
    expect(
      await run((_) async =>
          http.Response(jsonEncode({'valid': false, 'reason': 'package'}), 200)),
      LicenseVerdict.blocked,
    );
  });

  test('an older build is still ours', () async {
    expect(
      await run((_) async =>
          http.Response(jsonEncode({'valid': false, 'reason': 'version'}), 200)),
      LicenseVerdict.allowed,
    );
  });

  test('a dead endpoint never locks him out', () async {
    expect(await run((_) async => http.Response('oops', 500)), LicenseVerdict.allowed);
    expect(await run((_) async => http.Response('not json', 200)), LicenseVerdict.allowed);
    expect(await run((_) async => throw const Socketish()), LicenseVerdict.allowed);
  });

  test('no certificate to ask about means no check', () async {
    var calls = 0;
    final gate = LicenseGate(
      client: MockClient((_) async {
        calls++;
        return http.Response(jsonEncode({'valid': false, 'reason': 'signature'}), 200);
      }),
      signature: () async => '',
    );
    expect(await gate.check(), LicenseVerdict.allowed);
    expect(calls, 0);
  });

  test('the endpoint comes back whole from its scrambled bytes', () {
    expect(url.scheme, 'https');
    expect(url.host, isNotEmpty);
    expect(url.path, '/check');
  });
}

class Socketish implements Exception {
  const Socketish();
}
