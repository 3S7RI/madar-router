// ZTE request formats ported from Bawaba (MIT, Copyright (c) 2026 Mohamed Gado)
// https://github.com/Vette1123/bawaba
//
// Bawaba license:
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

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../models/network_models.dart';
import 'router_driver.dart';

/// ZTE ZXHN gateways (H188A, H168N, H288A). Read only: real sign-in, devices
/// and DSL line. Nothing is invented; writes are reported as unsupported.
///
/// Two web interfaces exist: "lp" (WE firmware, /getpage.lua) and "tag"
/// (newer, /?_type=menuView). Both are told apart at sign-in.
class ZteDriver extends RouterDriver {
  ZteDriver(super.config, {http.Client? client})
      : super(client: client ?? _clientFor(config.host));

  static const RouterDriverMeta driverMeta = RouterDriverMeta(
    id: 'zte',
    vendor: 'ZTE',
    name: 'ZTE ZXHN (WE)',
    models: ['H168N', 'H188A', 'H288A'],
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

  /// Home routers use self-signed certificates; accept them for this host only.
  static http.Client _clientFor(String host) => IOClient(
        HttpClient()
          ..badCertificateCallback = (cert, h, port) => h == host.split(':').first,
      );

  final Map<String, String> _jar = {'_TESTCOOKIESUPPORT': '1'};
  String _scheme = 'http';
  bool _tag = false;

  Uri _uri(String path) => Uri.parse('$_scheme://${config.host}$path');

  Map<String, String> get _headers => {
        'X-Requested-With': 'XMLHttpRequest',
        'Referer': '$_scheme://${config.host}/',
        'Origin': '$_scheme://${config.host}',
        'Cookie': _jar.entries.map((e) => '${e.key}=${e.value}').join('; '),
      };

  void _absorb(http.Response res) {
    final raw = res.headers['set-cookie'];
    if (raw == null) return;
    for (final chunk in raw.split(RegExp(r',(?=[^;,=]+=)'))) {
      final first = chunk.split(';').first;
      final i = first.indexOf('=');
      if (i > 0) _jar[first.substring(0, i).trim()] = first.substring(i + 1).trim();
    }
  }

  Future<String> _get(String path) async {
    final res = await client.get(_uri(path), headers: _headers).timeout(config.timeout);
    _absorb(res);
    return res.body;
  }

  Future<String> _post(String path, Map<String, String> form) async {
    final res = await client
        .post(_uri(path), headers: _headers, body: form)
        .timeout(config.timeout);
    _absorb(res);
    return res.body;
  }

  static String _hash(String s) => sha256.convert(utf8.encode(s)).toString();

  Future<String> _nonce(String path) async {
    final n = (await _get(path)).replaceAll(RegExp(r'<[^>]*>'), '').trim();
    if (!RegExp(r'^\w+$').hasMatch(n)) {
      throw const _ZteError('الراوتر ما بعتش كود تسجيل الدخول. السوفتوير ده لسه مش مدعوم.');
    }
    return n;
  }

  Map<String, dynamic>? _json(String text) {
    try {
      final v = jsonDecode(text);
      return v is Map<String, dynamic> ? v : null;
    } on FormatException {
      return null;
    }
  }

  Future<String> _landing() async {
    for (final scheme in const ['http', 'https']) {
      _scheme = scheme;
      try {
        final page = await _get('/');
        if (page.contains('Frm_Username') || page.contains('ZXHN')) return page;
      } catch (_) {
        // Try the other scheme.
      }
    }
    throw _ZteError('مش لاقي صفحة دخول ZTE على ${config.host}.');
  }

  Future<void> _login() async {
    final landing = await _landing();
    final entry = _json(await _get('/?_type=loginData&_tag=login_entry'));
    _tag = entry != null && (entry['sess_token'] is String || entry.containsKey('lockingTime'));

    if (_tag) {
      final salt = await _nonce('/?_type=loginData&_tag=login_token');
      final r = _json(await _post('/?_type=loginData&_tag=login_entry', {
        'action': 'login',
        'Username': config.username,
        'Password': _hash('${config.password}$salt'),
        '_sessionTOKEN': '${entry!['sess_token']}',
      }));
      final locked = int.tryParse('${r?['lockingTime']}') ?? 0;
      if (locked > 0) throw _ZteError('الراوتر مقفول مؤقتاً. استنى $locked ثانية.');
      final errMsg = '${r?['loginErrMsg'] ?? ''}';
      if (r == null || errMsg.isNotEmpty || (r['login_need_refresh'] != true && r['loginErrType'] != '')) {
        throw const _ZteError('الراوتر رفض تسجيل الدخول. راجع باسورد صفحة الإعدادات.');
      }
      return;
    }

    if (!landing.contains('Frm_Username')) {
      throw const _ZteError('صفحة دخول ZTE دي شكلها مش مدعوم لسه.');
    }
    final token = RegExp(r'addParameter\("_sessionTOKEN",\s*"([^"]+)"\)').firstMatch(landing)?.group(1);
    final nonce = await _nonce('/function_module/login_module/login_page/logintoken_lua.lua');
    await _post('/', {
      'Username': config.username,
      'Password': _hash('${config.password}$nonce'),
      'action': 'login',
      '_sessionTOKEN': ?token,
    });
    final after = await _get('/');
    if (RegExp(r'preempt_sessid|is configuring the device', caseSensitive: false).hasMatch(after)) {
      throw const _ZteError('في حد تاني داخل على صفحة الراوتر. اقفلها وحاول تاني.');
    }
    if (after.contains('Frm_Username')) {
      throw const _ZteError('الراوتر رفض تسجيل الدخول. راجع باسورد صفحة الإعدادات.');
    }
  }

  Future<void> _logout() async {
    try {
      if (_tag) {
        await _post('/?_type=loginData&_tag=logout_entry', {'IF_LogOff': '1'});
      } else {
        final main = await _get('/');
        final matches = RegExp('_sessionTmpToken\\s*=\\s*["\']([^"\']*)["\']').allMatches(main);
        if (matches.isEmpty) return;
        final token = matches.last.group(1)!.replaceAllMapped(RegExp(r'\\x([0-9a-fA-F]{2})'),
            (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)));
        await _post('/', {'IF_LogOff': '1', 'sess_token': token});
      }
    } catch (_) {
      // The session expires by itself.
    }
  }

  static String _decode(String s) => s
      .replaceAllMapped(RegExp(r'&#(x?)([0-9a-fA-F]+);'),
          (m) => String.fromCharCode(int.parse(m.group(2)!, radix: m.group(1)!.isEmpty ? 10 : 16)))
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&');

  /// Rows of every object in a ZTE XML reply, keyed by object id.
  static Map<String, List<Map<String, String>>> parseXml(String text) {
    final out = <String, List<Map<String, String>>>{};
    final objects = RegExp(r'<(OBJ_\w+|ID_\w+)>([\s\S]*?)</\1>');
    final instances = RegExp(r'<Instance>([\s\S]*?)</Instance>');
    final pairs = RegExp(r'<ParaName>([^<]*)</ParaName>\s*<ParaValue(?:/>|>([^<]*)</ParaValue>)');
    for (final o in objects.allMatches(text)) {
      for (final i in instances.allMatches(o.group(2)!)) {
        out.putIfAbsent(o.group(1)!, () => []).add({
          for (final p in pairs.allMatches(i.group(1)!)) p.group(1)!: _decode(p.group(2) ?? ''),
        });
      }
    }
    return out;
  }

  /// Opening the page first is what enables its data endpoint.
  Future<List<Map<String, String>>> _read(String page, String data, [String? object]) async {
    await _get(_tag
        ? '/?_type=menuView&_tag=$page&Menu3Location=0'
        : '/getpage.lua?pid=123&nextpage=${page}_t.lp&Menu3Location=0');
    final url = _tag
        ? '/?_type=menuData&_tag=$data'
        : '/common_page/${data.contains('.lua') ? data : '${data}_lua.lua'}';
    final objs = parseXml(await _get(url));
    if (objs.isEmpty) return [];
    return objs[object] ?? (object == null ? objs.values.first : []);
  }

  Future<List<NetworkDevice>> _devices() async {
    final rows = <Map<String, String>>[];
    if (_tag) {
      rows.addAll(await _read('homePage', 'wlan_homepage_lua.lua&InstNum=50', 'OBJ_ACCESSDEV_ID'));
    } else {
      const page = 'Localnet_LocalnetStatusAd';
      rows.addAll(await _read(page, 'Localnet_WLAN_AccessDev'));
      rows.addAll(await _read(page, 'home_lanDevice'));
    }
    final byMac = <String, NetworkDevice>{};
    for (final r in rows) {
      final mac = (r['MACAddress'] ?? '').toUpperCase().replaceAll('-', ':');
      if (!RegExp(r'^([0-9A-F]{2}:){5}[0-9A-F]{2}$').hasMatch(mac)) continue;
      final host = (r['HostName'] ?? '').trim();
      byMac.putIfAbsent(
        mac,
        () => NetworkDevice(
          mac: mac,
          name: host.isEmpty ? 'جهاز $mac' : host,
          vendor: '',
          kind: DeviceKind.unknown,
          ip: r['IPAddress'] ?? '',
          memberId: null,
          online: true,
          blocked: false,
          unknown: true,
          signal: 0,
          downMbps: 0,
          usedGB: 0,
          limitMbps: 0,
        ),
      );
    }
    return byMac.values.toList();
  }

  Future<LineStats?> _line() async {
    final rows = _tag
        ? await _read('dslWanStatus', 'dsl_interface_status_lua.lua', 'OBJ_DSLINTERFACE_ID')
        : await _read('Internet_AdminInternetStatus_DSL', 'internet_dsl_interface');
    if (rows.isEmpty) return null;
    final l = rows.first;
    double n(String k) => double.tryParse(l[k] ?? '') ?? 0;
    // The newer interface reports dB values in tenths.
    final db = _tag ? 10 : 1;
    if (n('Downstream_current_rate') == 0) return null;
    return LineStats(
      snrDown: n('Downstream_noise_margin') / db,
      snrUp: n('Upstream_noise_margin') / db,
      attenuationDown: n('Downstream_attenuation') / db,
      attenuationUp: n('Upstream_attenuation') / db,
      syncDownMbps: n('Downstream_current_rate') / 1000,
      syncUpMbps: n('Upstream_current_rate') / 1000,
      maxDownMbps: n('Downstream_max_rate') / 1000,
      crcErrors: n('DownCrc_errors').toInt(),
      uptimeHours: 0,
    );
  }

  @override
  Future<DriverConnectionResult> connect() async {
    try {
      await _login();
      await _logout();
      return const DriverConnectionResult(
        ok: true,
        message: 'تم تسجيل الدخول على راوتر ZTE بنجاح.',
        detectedModel: 'ZTE ZXHN',
      );
    } on _ZteError catch (e) {
      return DriverConnectionResult(ok: false, message: e.message);
    } catch (e) {
      return DriverConnectionResult(ok: false, message: 'تعذر الاتصال براوتر ZTE: $e');
    }
  }

  @override
  Future<RouterSnapshot> fetchSnapshot() async {
    try {
      await _login();
    } on _ZteError catch (e) {
      return RouterSnapshot(errors: [e.message]);
    } catch (e) {
      return RouterSnapshot(errors: ['تعذر الاتصال براوتر ZTE: $e']);
    }
    final errors = <String>[];
    var devices = <NetworkDevice>[];
    LineStats? line;
    try {
      devices = await _devices();
      line = await _line();
    } catch (e) {
      errors.add('القراءة من الراوتر وقفت في النص. جرّب تحديث تاني.');
    }
    await _logout();
    if (devices.isEmpty) errors.add('الراوتر ما طلّعش قائمة أجهزة.');
    if (line == null) errors.add('الراوتر ما طلّعش بيانات خط DSL.');
    return RouterSnapshot(model: 'ZTE ZXHN', devices: devices, lineStats: line, errors: errors);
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
      'التعديل على راوتر ZTE لسه مش مدعوم. استخدم صفحة الراوتر.');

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

class _ZteError implements Exception {
  const _ZteError(this.message);
  final String message;
}
