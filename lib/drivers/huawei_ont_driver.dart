// Huawei ONT request formats ported from Bawaba
// https://github.com/Vette1123/bawaba
//
// MIT License
//
// Copyright (c) 2026 Mohamed Gado
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../models/network_models.dart';
import 'router_driver.dart';

/// WE's Huawei DN8245V (and HG8245 / EG8145 family). Read only.
/// Data pages are .asp files holding JavaScript literals.
class HuaweiOntDriver extends RouterDriver {
  HuaweiOntDriver(super.config, {http.Client? client})
      : super(
          client: client ??
              IOClient(HttpClient()
                ..badCertificateCallback =
                    (cert, h, port) => h == config.host.split(':').first),
        );

  static const RouterDriverMeta driverMeta = RouterDriverMeta(
    id: 'huawei-ont',
    vendor: 'Huawei',
    name: 'Huawei DN8245V (WE)',
    models: ['DN8245V', 'HG8245H', 'EG8145V5'],
    quotaSummary: 'قراءة فقط: الأجهزة المتصلة وبيانات خط DSL',
    isExactQuota: false,
    defaultHost: '192.168.1.1',
    capabilities: RouterCapabilities(
      perDeviceQuota: false,
      perDeviceSpeedLimit: false,
      macFiltering: false,
      guestWifi: false,
      dnsConfig: false,
      dslDiagnostics: true,
      backupRestore: false,
      reboot: false,
      wifiSettings: false,
    ),
  );

  @override
  RouterDriverMeta get meta => driverMeta;

  String _scheme = 'http';
  String _cookie = 'Cookie=body:Language:english:id=-1';

  Uri _uri(String path) => Uri.parse('$_scheme://${config.host}$path');

  Map<String, String> get _headers => {
        'Cookie': _cookie,
        'Referer': '$_scheme://${config.host}/',
      };

  Future<http.Response> _post(String path, [Map<String, String> form = const {}]) =>
      client.post(_uri(path), headers: _headers, body: form).timeout(config.timeout);

  /// Signs in once. A refused password is never retried, so the router
  /// does not lock because of the app.
  Future<String?> _login() async {
    // An empty password still counts as a failed try on the router.
    if (config.password.isEmpty) return 'اكتب باسورد صفحة الراوتر الأول.';
    String? token;
    for (final scheme in const ['http', 'https']) {
      _scheme = scheme;
      try {
        final res = await _post('/asp/GetRandCount.asp');
        final t = res.body.replaceAll('\uFEFF', '').replaceAll('ï»¿', '').trim();
        if (res.statusCode == 200 && RegExp(r'^[0-9a-fA-F]+$').hasMatch(t)) {
          token = t;
          break;
        }
      } catch (_) {
        // Try the other scheme.
      }
    }
    if (token == null) return 'مش لاقي صفحة دخول Huawei DN8245V على ${config.host}.';
    final res = await _post('/login.cgi', {
      'UserName': config.username,
      'PassWord': base64Encode(utf8.encode(config.password)),
      'Language': 'english',
      'x.X_HW_Token': token,
    });
    final sid = RegExp(r'Cookie=(sid=[^;]+)').firstMatch(res.headers['set-cookie'] ?? '');
    if (sid == null) {
      return 'الراوتر رفض الدخول. راجع الباسورد، ولو في حد فاتح صفحة الراوتر اقفلها.';
    }
    _cookie = 'Cookie=${sid.group(1)}';
    return null;
  }

  Future<void> _logout() async {
    try {
      final token = (await _post('/html/ssmp/common/GetRandToken.asp')).body.trim();
      await _post('/logout.cgi?RequestFile=html/logout.html', {'x.X_HW_Token': token});
    } catch (_) {
      // The session expires by itself.
    }
    _cookie = 'Cookie=body:Language:english:id=-1';
  }

  static String _unescape(String s) =>
      s.replaceAllMapped(RegExp(r'\\(x[0-9a-fA-F]{2}|u[0-9a-fA-F]{4}|.)'), (m) {
        final e = m.group(1)!;
        return e.length > 1 ? String.fromCharCode(int.parse(e.substring(1), radix: 16)) : e;
      });

  /// Arguments of every `new ctor("a","b",...)` on a page.
  static List<List<String>> objects(String text, List<String> ctors) {
    final out = <List<String>>[];
    final call = RegExp('new\\s+(?:${ctors.join('|')})\\s*\\(([^)]*(?:\\)[^;,\\]]*)*?)\\)\\s*(?=[,;\\]\\n]|\$)');
    final arg = RegExp('"((?:[^"\\\\]|\\\\.)*)"|\'((?:[^\'\\\\]|\\\\.)*)\'|([^,\\s"\']+)');
    for (final m in call.allMatches(text)) {
      out.add([
        for (final a in arg.allMatches(m.group(1)!))
          _unescape(a.group(1) ?? a.group(2) ?? a.group(3) ?? ''),
      ]);
    }
    return out;
  }

  /// Rows keyed by the page's own constructor parameter names.
  static List<Map<String, String>> records(String text, String ctor) {
    final decl = RegExp('function\\s+$ctor\\s*\\(([^)]*)\\)').firstMatch(text);
    if (decl == null) return [];
    final fields = decl.group(1)!.split(',').map((f) => f.trim()).toList();
    return [
      for (final args in objects(text, [ctor]))
        {for (var i = 0; i < fields.length && i < args.length; i++) fields[i]: args[i]},
    ];
  }

  Future<List<NetworkDevice>> _devices() async {
    final res = await _post('/html/bbsp/common/GetLanUserDevInfo.asp');
    final byMac = <String, NetworkDevice>{};
    for (final a in objects(res.body, ['USERDevice', 'USERDeviceNew'])) {
      if (a.length < 7) continue;
      final mac = a[2].toUpperCase().replaceAll('-', ':');
      if (!RegExp(r'^([0-9A-F]{2}:){5}[0-9A-F]{2}$').hasMatch(mac)) continue;
      final online = a[6].toLowerCase() == 'online';
      if (byMac[mac]?.online == true) continue;
      final host = a.length > 9 && a[9] != '--' ? a[9].trim() : '';
      byMac[mac] = NetworkDevice(
        mac: mac,
        name: host.isEmpty ? 'جهاز $mac' : host,
        vendor: '',
        kind: DeviceKind.unknown,
        ip: a[1],
        memberId: null,
        online: online,
        blocked: false,
        unknown: true,
        signal: 0,
        downMbps: 0,
        usedGB: 0,
        limitMbps: 0,
      );
    }
    return byMac.values.toList();
  }

  Future<LineStats?> _line() async {
    final res = await client
        .get(_uri('/html/ssmp/deviceinfo/dslinfo.asp'), headers: _headers)
        .timeout(config.timeout);
    final rows = objects(res.body, ['DSLInfo']);
    if (rows.isEmpty || rows.first.length < 4) return null;
    final a = rows.first;
    final named = records(res.body, 'DSLInfo');
    double pick(String pattern) {
      if (named.isEmpty) return 0;
      for (final e in named.first.entries) {
        if (RegExp(pattern, caseSensitive: false).hasMatch(e.key)) {
          return double.tryParse(e.value) ?? 0;
        }
      }
      return 0;
    }

    final down = double.tryParse(a[3]) ?? 0;
    if (down == 0) return null;
    return LineStats(
      // The router keeps dB values in tenths.
      snrDown: pick('down.*(snr|noise|margin)') / 10,
      snrUp: pick('up.*(snr|noise|margin)') / 10,
      attenuationDown: pick('down.*atten') / 10,
      attenuationUp: pick('up.*atten') / 10,
      syncDownMbps: down / 1000,
      syncUpMbps: (double.tryParse(a[2]) ?? 0) / 1000,
      maxDownMbps: pick('down.*max') / 1000,
      crcErrors: 0,
      uptimeHours: 0,
    );
  }

  @override
  Future<DriverConnectionResult> connect() async {
    try {
      final err = await _login();
      if (err != null) return DriverConnectionResult(ok: false, message: err);
      await _logout();
      return const DriverConnectionResult(
        ok: true,
        message: 'تم تسجيل الدخول على راوتر Huawei بنجاح.',
        detectedModel: 'Huawei DN8245V',
      );
    } catch (e) {
      return DriverConnectionResult(ok: false, message: 'تعذر الاتصال براوتر Huawei: $e');
    }
  }

  @override
  Future<RouterSnapshot> fetchSnapshot() async {
    final errors = <String>[];
    var devices = <NetworkDevice>[];
    LineStats? line;
    try {
      final err = await _login();
      if (err != null) return RouterSnapshot(errors: [err]);
      devices = await _devices();
      line = await _line();
    } catch (e) {
      errors.add('القراءة وقفت: $e');
    }
    await _logout();
    if (devices.isEmpty) errors.add('الراوتر ما طلّعش قائمة أجهزة.');
    if (line == null) errors.add('الراوتر ما طلّعش بيانات خط DSL.');
    return RouterSnapshot(model: 'Huawei DN8245V', devices: devices, lineStats: line, errors: errors);
  }

  @override
  Future<LineStats> fetchLineStats() async {
    final snap = await fetchSnapshot();
    final line = snap.lineStats;
    if (line == null) {
      throw Exception(snap.errors.isNotEmpty ? snap.errors.first : 'تعذر قراءة الخط.');
    }
    return line;
  }

  Never _readOnly() => throw UnsupportedError(
      'التعديل على الراوتر ده لسه مش مدعوم. استخدم صفحة الراوتر.');

  @override
  Future<void> setDeviceBlocked(String mac, bool blocked) async => _readOnly();

  @override
  Future<void> setDeviceSpeedLimit(String mac, int limitMbps) async => _readOnly();

  @override
  Future<void> updateWifi(WifiSettings settings) async => _readOnly();

  @override
  Future<void> updateDns(String primary, String secondary) async => _readOnly();

  @override
  Future<void> reboot() async => _readOnly();
}
