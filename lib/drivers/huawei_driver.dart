import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../models/network_models.dart';
import 'router_driver.dart';

/// Real adapter for Huawei / WE Home Gateway routers (DG8045, DN8245V,
/// DN8245X6, HG630V2, HG633, HG531V1) using the same JSON API as the
/// router's own web UI:
///
///   GET  /                        -> csrf_param/csrf_token metas + cookie
///   POST /api/system/user_login   -> {csrf:{...}, data:{UserName, Password}}
///   Password digest = SHA256(user + base64(SHA256hex(password))
///                            + csrf_param + csrf_token)
///   GET  /api/system/deviceinfo, /api/ntwk/dslinfo,
///        /api/system/hostinfo?type=..., /api/ntwk/WlanBasic,
///        /api/ntwk/wan_st, /api/ntwk/wan?type=active
///
/// Responses may be wrapped in `while(1);/* ... */`. Field names vary by
/// firmware, so parsing searches recursively for known key variants and
/// only reports values actually present — never invented numbers.
class HuaweiDriver extends RouterDriver {
  HuaweiDriver(super.config, {super.client});

  String? _csrfParam;
  String? _csrfToken;
  String? _cookie;
  String? _loggedInUser;
  String? _model;

  static const RouterDriverMeta driverMeta = RouterDriverMeta(
    id: 'huawei',
    vendor: 'Huawei / WE',
    name: 'Huawei / WE Home Gateway',
    models: ['DG8045', 'DN8245V', 'DN8245X6', 'HG630V2', 'HG633', 'HG531V1'],
    quotaSummary: 'قراءة حقيقية: أجهزة + خط + واي فاي (الاستهلاك حسب السوفتوير)',
    isExactQuota: false,
    defaultHost: '192.168.1.1',
    capabilities: RouterCapabilities(
      perDeviceQuota: false,
      perDeviceSpeedLimit: false,
      macFiltering: true,
      guestWifi: true,
      dnsConfig: true,
      dslDiagnostics: true,
      backupRestore: true,
      reboot: true,
      wifiSettings: true,
    ),
  );

  @override
  RouterDriverMeta get meta => driverMeta;

  Map<String, String> get _headers => {
        'Accept': 'application/json, text/javascript, */*; q=0.01',
        'X-Requested-With': 'XMLHttpRequest',
        'Referer': 'http://${config.host}/',
        'Cookie': ?_cookie,
      };

  /// Huawei login digest: SHA256(user + base64(SHA256hex(pw)) + param + token)
  static String buildPasswordDigest({
    required String username,
    required String password,
    required String csrfParam,
    required String csrfToken,
  }) {
    final passHashHex = sha256.convert(utf8.encode(password)).toString();
    final b64 = base64Encode(utf8.encode(passHashHex));
    return sha256
        .convert(utf8.encode('$username$b64$csrfParam$csrfToken'))
        .toString();
  }

  void _absorbCookies(http.Response res) {
    final raw = res.headers['set-cookie'];
    if (raw == null || raw.isEmpty) return;
    final jar = <String, String>{};
    if (_cookie != null) {
      for (final part in _cookie!.split(';')) {
        final i = part.indexOf('=');
        if (i > 0) jar[part.substring(0, i).trim()] = part.substring(i + 1).trim();
      }
    }
    // set-cookie may contain several cookies; take name=value before ';'
    for (final chunk in raw.split(RegExp(r',(?=[^;,]+=)'))) {
      final first = chunk.split(';').first.trim();
      final i = first.indexOf('=');
      if (i > 0) jar[first.substring(0, i).trim()] = first.substring(i + 1).trim();
    }
    _cookie = jar.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }

  bool _extractCsrf(String html) {
    String? meta(String name) => RegExp(
          'name="$name"\\s+content="([^"]*)"',
        ).firstMatch(html)?.group(1) ??
        RegExp('content="([^"]*)"\\s+name="$name"').firstMatch(html)?.group(1);
    _csrfParam = meta('csrf_param');
    _csrfToken = meta('csrf_token');
    return _csrfParam != null && _csrfToken != null;
  }

  String _detectModelIn(String text) {
    final up = text.toUpperCase();
    for (final m in driverMeta.models) {
      if (up.contains(m)) return 'WE $m';
    }
    if (up.contains('HUAWEI')) return 'Huawei Gateway';
    return '';
  }

  /// One login attempt with [username]. Returns null on success, else an
  /// Arabic failure reason.
  Future<String?> _tryLogin(String username) async {
    final home = await client
        .get(endpoint('/'), headers: _headers)
        .timeout(config.timeout);
    _absorbCookies(home);
    if (home.statusCode < 200 || home.statusCode >= 400) {
      return 'الراوتر رد بحالة HTTP ${home.statusCode} على ${config.host}.';
    }
    final model = _detectModelIn(home.body);
    if (model.isNotEmpty) _model = model;
    if (!_extractCsrf(home.body)) {
      return 'صفحة دخول الراوتر مختلفة عن المتوقع (مفيش csrf) — يمكن ده مش راوتر Huawei/WE أو السوفتوير مختلف.';
    }
    final digest = buildPasswordDigest(
      username: username,
      password: config.password,
      csrfParam: _csrfParam!,
      csrfToken: _csrfToken!,
    );
    final res = await client
        .post(
          endpoint('/api/system/user_login'),
          headers: {..._headers, 'Content-Type': 'application/json;charset=UTF-8'},
          body: jsonEncode({
            'csrf': {'csrf_param': _csrfParam, 'csrf_token': _csrfToken},
            'data': {'UserName': username, 'Password': digest},
          }),
        )
        .timeout(config.timeout);
    _absorbCookies(res);
    final body = _unwrap(res.body);
    final lower = body.toLowerCase();
    final ok = lower.contains('"errorcategory":"ok"') ||
        lower.contains('"errorcategory": "ok"') ||
        RegExp(r'"err"\s*:\s*0').hasMatch(lower) ||
        lower.contains('"result":"ok"') ||
        lower.contains('"success":true');
    if (ok) {
      _loggedInUser = username;
      return null;
    }
    // Some firmwares return empty/redirect on success: verify by reading
    // deviceinfo; if it yields a model, we are in.
    if (res.statusCode >= 200 && res.statusCode < 400 && body.trim().length < 80) {
      final info = await _getJson('/api/system/deviceinfo');
      if (info != null && _findString(info, _modelKeys) != null) {
        _loggedInUser = username;
        return null;
      }
    }
    return 'الراوتر رفض تسجيل الدخول (HTTP ${res.statusCode}).';
  }

  Future<String?> _login() async {
    final users = <String>{
      if (config.username.trim().isNotEmpty) config.username.trim(),
      'admin',
      'user',
      '',
    };
    String? lastError;
    for (final user in users) {
      try {
        final err = await _tryLogin(user);
        if (err == null) return null;
        lastError = err;
        if (err.contains('مفيش csrf') || err.contains('HTTP 5')) break;
      } catch (e) {
        return 'تعذر الوصول للراوتر على ${config.host}. تأكد إنك متصل بواي فاي البيت وإن عنوان الراوتر صح. ($e)';
      }
    }
    return 'باسورد الراوتر غلط أو مختلف عن باسورد الواي فاي. جرّب باسورد صفحة إعدادات الراوتر (غالباً مكتوب على ضهره). ${lastError ?? ''}';
  }

  @override
  Future<DriverConnectionResult> connect() async {
    final err = await _login();
    if (err != null) return DriverConnectionResult(ok: false, message: err);
    final info = await _getJson('/api/system/deviceinfo');
    final model = (info == null ? null : _findString(info, _modelKeys)) ?? _model;
    return DriverConnectionResult(
      ok: true,
      message: 'تم تسجيل الدخول على الراوتر${model != null ? ' ($model)' : ''} بنجاح${_loggedInUser != null && _loggedInUser!.isNotEmpty ? ' كمستخدم $_loggedInUser' : ''}.',
      detectedModel: model == null ? null : _prettyModel(model),
    );
  }

  String _prettyModel(String raw) {
    final detected = _detectModelIn(raw);
    return detected.isNotEmpty ? detected : raw;
  }

  String _unwrap(String body) {
    var b = body.trim();
    if (b.startsWith('while(1);')) b = b.substring('while(1);'.length).trim();
    if (b.startsWith('/*')) b = b.substring(2).trim();
    if (b.endsWith('*/')) b = b.substring(0, b.length - 2).trim();
    return b;
  }

  Future<dynamic> _getJson(String path) async {
    try {
      final res = await client
          .get(endpoint(path), headers: _headers)
          .timeout(config.timeout);
      _absorbCookies(res);
      if (res.statusCode != 200) return null;
      final body = _unwrap(res.body);
      if (body.isEmpty || body.startsWith('<')) return null;
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  // ---- recursive field search (firmware variants) ----
  static const _modelKeys = ['modelname', 'devicename', 'productname', 'model', 'hardwareversion'];
  static const _macKeys = ['macaddress', 'mac', 'hostmac', 'physaddress'];
  static const _ipKeys = ['ipaddress', 'ip', 'hostip'];
  static const _nameKeys = ['hostname', 'devicename', 'name', 'alias'];

  Iterable<Map<String, dynamic>> _maps(dynamic node) sync* {
    if (node is Map<String, dynamic>) {
      yield node;
      for (final v in node.values) {
        yield* _maps(v);
      }
    } else if (node is List) {
      for (final v in node) {
        yield* _maps(v);
      }
    }
  }

  static bool _truthy(dynamic v) =>
      v == true || v == 1 || '$v' == '1' || '$v'.toLowerCase() == 'true';

  bool _monitoring = false;

  /// Reads only the WAN traffic counters and keeps the signed-in session open
  /// between calls, so the speed can be measured every few seconds without
  /// signing in again each time. Null when the router does not answer.
  Future<(int, int)?> counters() async {
    if (!_monitoring) {
      final err = await _login();
      if (err != null) throw Exception(err);
      _monitoring = true;
    }
    for (final path in const [
      '/api/ntwk/wan_st',
      '/api/ntwk/wan?type=active',
      '/api/ntwk/wan',
    ]) {
      final wan = await _getJson(path);
      if (wan == null) continue;
      final down = _findNum(wan, [
        'bytesreceived',
        'totalbytesreceived',
        'rxbytes',
        'downbytes',
        'totaldownload',
        'downloadbytes',
      ])?.toInt();
      final up = _findNum(wan, [
        'bytessent',
        'totalbytessent',
        'txbytes',
        'upbytes',
        'totalupload',
        'uploadbytes',
      ])?.toInt();
      if (down != null || up != null) return (down ?? 0, up ?? 0);
    }
    _monitoring = false;
    return null;
  }

  @override
  void dispose() {
    _monitoring = false;
    super.dispose();
  }

  dynamic _value(Map<String, dynamic> map, List<String> keys) {
    for (final e in map.entries) {
      if (keys.contains(e.key.toLowerCase())) return e.value;
    }
    return null;
  }

  String? _findString(dynamic node, List<String> keys) {
    for (final m in _maps(node)) {
      final v = _value(m, keys);
      if (v is String && v.trim().isNotEmpty) return v.trim();
      if (v is num) return v.toString();
    }
    return null;
  }

  double? _findNum(dynamic node, List<String> keys) {
    for (final m in _maps(node)) {
      final v = _value(m, keys);
      if (v is num) return v.toDouble();
      if (v is String) {
        final parsed = double.tryParse(v.replaceAll(RegExp(r'[^0-9.\-]'), ''));
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  List<NetworkDevice> _parseDevices(List<dynamic> payloads) {
    final byMac = <String, NetworkDevice>{};
    for (final payload in payloads) {
      for (final m in _maps(payload)) {
        final macRaw = _value(m, _macKeys);
        if (macRaw is! String) continue;
        final mac = macRaw.trim().toUpperCase().replaceAll('-', ':');
        if (!RegExp(r'^([0-9A-F]{2}:){5}[0-9A-F]{2}$').hasMatch(mac)) continue;
        if (byMac.containsKey(mac)) continue;
        final name = _value(m, _nameKeys);
        final ip = _value(m, _ipKeys);
        final rssi = _value(m, ['rssi', 'signal', 'signalstrength']);
        final active = _value(m, ['active', 'online', 'status', 'state']);
        byMac[mac] = NetworkDevice(
          mac: mac,
          name: (name is String && name.trim().isNotEmpty) ? name.trim() : 'جهاز $mac',
          vendor: '',
          kind: DeviceKind.unknown,
          ip: ip is String ? ip : '',
          memberId: null,
          online: active == null || active == true || active == 1 || '$active'.toLowerCase() == 'online' || '$active' == '1',
          blocked: false,
          unknown: true,
          signal: rssi is num ? rssi.toInt().abs().clamp(0, 100) : 0,
          downMbps: _deviceRate(m) ?? 0,
          usedGB: 0,
          limitMbps: 0,
          totalBytes: _deviceBytes(m),
          connectedSince: _deviceSince(m),
        )
          ..hasRate = _deviceRate(m) != null;
      }
    }
    return byMac.values.toList();
  }

  /// The router's byte counter for one device, when the payload has one.
  /// Rates (bits per second) are not counters, so they are not used here.
  int? _deviceBytes(Map<String, dynamic> m) {
    // The Huawei host payload carries TxKBytes and RxKBytes per device, in
    // kilobytes. Some firmwares leave them at zero even while the device is
    // busy, so a zero here means "not reported", never "used nothing".
    final downKb = _findNum(m, ['rxkbytes', 'downkbytes', 'rxkb']);
    final upKb = _findNum(m, ['txkbytes', 'upkbytes', 'txkb']);
    if (downKb != null || upKb != null) {
      final kb = (downKb ?? 0) + (upKb ?? 0);
      if (kb > 0) return (kb * 1024).toInt();
    }
    final down = _findNum(m, ['downbytes', 'rxbytes', 'receivedbytes']);
    final up = _findNum(m, ['upbytes', 'txbytes', 'sentbytes']);
    if (down != null || up != null) {
      final total = (down ?? 0) + (up ?? 0);
      if (total > 0) return total.toInt();
    }
    final total = _findNum(m, ['totalbytes', 'bytecount', 'usedbytes']);
    return (total != null && total > 0) ? total.toInt() : null;
  }

  /// The device's current rate in Mbps, when the payload reports one. The
  /// router states it in bits per second; anything small is kilobits.
  double? _deviceRate(Map<String, dynamic> m) {
    final raw = _findNum(m, [
      'downrate',
      'downbandwidth',
      'downspeed',
      'rxrate',
      'currratedown',
    ]);
    if (raw == null || raw <= 0) return null;
    return raw > 100000 ? raw / 1e6 : raw / 1e3;
  }

  /// When the device joined, from the connection time the payload carries.
  DateTime? _deviceSince(Map<String, dynamic> m) {
    final secs = _findNum(m, [
      'accesstime',
      'connecttime',
      'activetime',
      'assoctime',
      'onlinetime',
      'leasetime',
    ]);
    if (secs == null || secs <= 0) return null;
    return DateTime.now().subtract(Duration(seconds: secs.toInt()));
  }

  LineStats? _parseLine(dynamic dsl) {
    if (dsl == null) return null;
    final downKbps = _findNum(dsl, ['downcurrrate', 'downstreamcurrrate', 'downstreamcurrentrate', 'currratedown']);
    final upKbps = _findNum(dsl, ['upcurrrate', 'upstreamcurrrate', 'upstreamcurrentrate', 'currrateup']);
    if (downKbps == null && upKbps == null) return null;
    double mbps(double? kbps) => kbps == null ? 0 : (kbps > 1000 ? kbps / 1000 : kbps);
    return LineStats(
      snrDown: _findNum(dsl, ['downsnr', 'downstreamsnrmargin', 'snrdown', 'downstreamsnr']) ?? 0,
      snrUp: _findNum(dsl, ['upsnr', 'upstreamsnrmargin', 'snrup', 'upstreamsnr']) ?? 0,
      attenuationDown: _findNum(dsl, ['downattenuation', 'downstreamattenuation', 'lineattenuationdown']) ?? 0,
      attenuationUp: _findNum(dsl, ['upattenuation', 'upstreamattenuation', 'lineattenuationup']) ?? 0,
      syncDownMbps: mbps(downKbps),
      syncUpMbps: mbps(upKbps),
      maxDownMbps: mbps(_findNum(dsl, ['downstreammaxbitrate', 'downmaxrate', 'downstreammaxrate'])),
      crcErrors: (_findNum(dsl, ['downcrc', 'downstreamcrcerrors', 'crcerrors']) ?? 0).toInt(),
      uptimeHours: 0,
    );
  }

  @override
  Future<RouterSnapshot> fetchSnapshot() async {
    final err = await _login();
    if (err != null) return RouterSnapshot(errors: [err]);
    final errors = <String>[];

    final info = await _getJson('/api/system/deviceinfo');
    final modelRaw = info == null ? _model : (_findString(info, _modelKeys) ?? _model);
    final uptime = info == null ? null : _findNum(info, ['uptime'])?.toInt();

    final hostPayloads = <dynamic>[];
    for (final path in const [
      '/api/system/hostinfo?type=homehost',
      '/api/system/hostinfo?type=wifihost',
      '/api/system/hostinfo?type=ethhost',
      '/api/system/hostinfo?type=guesthost',
      '/api/system/HostInfo',
    ]) {
      final p = await _getJson(path);
      if (p != null) hostPayloads.add(p);
    }
    final devices = _parseDevices(hostPayloads);
    if (devices.isEmpty) {
      errors.add('الراوتر ما طلّعش قائمة أجهزة في القراءة دي.');
    }

    final dsl = await _getJson('/api/ntwk/dslinfo');
    final line = _parseLine(dsl);
    if (line == null) errors.add('الراوتر ما طلّعش بيانات خط DSL في القراءة دي.');

    String? ssid;
    String? wifiPass;
    String? guestSsid;
    bool? guestEnabled;
    bool? hidden24;
    bool? enabled24;
    for (final path in const ['/api/ntwk/WlanBasic', '/api/ntwk/wlanbasic', '/api/ntwk/wlan_basic']) {
      final wlan = await _getJson(path);
      if (wlan == null) continue;
      for (final m in _maps(wlan)) {
        final s = _value(m, ['ssid']);
        if (s is! String || s.trim().isEmpty) continue;
        final isGuest = s.toLowerCase().contains('guest') ||
            _value(m, ['isguest', 'guest']) == true ||
            _value(m, ['isguest', 'guest']) == 1;
        wifiPass ??= _findString(
          m,
          const ['wpapresharedkey', 'wpapskkey', 'pskkey', 'presharedkey', 'wpapsk'],
        );
        final enabled = _value(m, ['enable', 'enabled', 'wlanenable']);
        if (isGuest) {
          guestSsid = s.trim();
          guestEnabled = enabled == true || enabled == 1 || '$enabled' == '1';
        } else {
          ssid ??= s.trim();
          final adv = _value(m, [
            'ssidadvertisementenabled',
            'ssidadvertisement',
            'ssidbroadcastenabled',
          ]);
          if (adv != null) hidden24 = !_truthy(adv);
          final on = _value(m, ['enable', 'enabled', 'wlanenable']);
          if (on != null) enabled24 = _truthy(on);
        }
      }
      if (ssid != null) break;
    }

    // The key lives on its own page on the HiLink API.
    if (wifiPass == null) {
      for (final path in const [
        '/api/wlan/security-settings',
        '/api/ntwk/wlan/security-settings',
      ]) {
        final sec = await _getJson(path);
        if (sec == null) continue;
        final k = _findString(sec, const [
          'wpapresharedkey',
          'wpapskkey',
          'pskkey',
          'presharedkey',
          'wpapsk',
        ]);
        if (k != null) {
          wifiPass = k;
          break;
        }
      }
    }
    if (wifiPass != null && (wifiPass.length < 8 || wifiPass.length > 63)) {
      wifiPass = null;
    }

    int? wanDown;
    int? wanUp;
    for (final path in const ['/api/ntwk/wan_st', '/api/ntwk/wan?type=active', '/api/ntwk/wan']) {
      final wan = await _getJson(path);
      if (wan == null) continue;
      wanDown = _findNum(wan, ['bytesreceived', 'totalbytesreceived', 'rxbytes', 'downbytes', 'totaldownload', 'downloadbytes'])?.toInt();
      wanUp = _findNum(wan, ['bytessent', 'totalbytessent', 'txbytes', 'upbytes', 'totalupload', 'uploadbytes'])?.toInt();
      if (wanDown != null || wanUp != null) break;
    }

    return RouterSnapshot(
      model: modelRaw == null ? null : _prettyModel(modelRaw),
      devices: devices,
      lineStats: line,
      ssid: ssid,
      wifiPass: wifiPass,
      guestSsid: guestSsid,
      guestEnabled: guestEnabled,
      wanDownBytes: wanDown,
      wanUpBytes: wanUp,
      hidden24: hidden24,
      enabled24: enabled24,
      uptimeSeconds: uptime,
      errors: errors,
    );
  }

  Future<void> _postWithCsrf(String path, Map<String, dynamic> data) async {
    // Refresh csrf from a page load, like the web UI does before writes.
    try {
      final page = await client
          .get(endpoint('/html/advance.html'), headers: _headers)
          .timeout(config.timeout);
      _absorbCookies(page);
      _extractCsrf(page.body);
    } catch (_) {}
    final res = await client
        .post(
          endpoint(path),
          headers: {..._headers, 'Content-Type': 'application/json;charset=UTF-8'},
          body: jsonEncode({
            'csrf': {'csrf_param': _csrfParam, 'csrf_token': _csrfToken},
            'data': data,
          }),
        )
        .timeout(config.timeout);
    _absorbCookies(res);
    if (res.statusCode < 200 || res.statusCode >= 400) {
      throw Exception('الراوتر رفض العملية (HTTP ${res.statusCode}).');
    }
  }

  @override
  Future<void> setDeviceBlocked(String mac, bool blocked) async {
    final err = await _login();
    if (err != null) throw Exception(err);
    await _postWithCsrf('/api/ntwk/macfilter', {
      'MACAddress': mac,
      'Enable': blocked ? 1 : 0,
    });
  }

  @override
  Future<void> setDeviceSpeedLimit(String mac, int limitMbps) async {
    throw UnsupportedError(
      'راوتر Huawei العادي يدعم تحديد السرعة الكلية فقط وليس لكل جهاز بشكل مستقل.',
    );
  }

  @override
  Future<LineStats> fetchLineStats() async {
    final snap = await fetchSnapshot();
    final line = snap.lineStats;
    if (line == null) {
      throw Exception(snap.errors.isNotEmpty ? snap.errors.first : 'تعذر قراءة بيانات الخط من الراوتر.');
    }
    return line;
  }

  @override
  Future<void> updateWifi(WifiSettings settings) async {
    final err = await _login();
    if (err != null) throw Exception(err);
    await _postWithCsrf('/api/ntwk/wlanbasic', {
      'SSID': settings.ssid24,
      'PreSharedKey': settings.pass24,
      'SSIDAdvertisementEnabled': !settings.hidden24,
      'Enable': settings.enabled24,
      'MaxAssociateNum': settings.maxClients,
    });
  }

  @override
  Future<void> updateDns(String primary, String secondary) async {
    final err = await _login();
    if (err != null) throw Exception(err);
    await _postWithCsrf('/api/ntwk/lan_dns', {
      'DNSServers': '$primary,$secondary',
    });
  }

  @override
  Future<void> reboot() async {
    final err = await _login();
    if (err != null) throw Exception(err);
    await _postWithCsrf('/api/service/reboot.cgi', {});
  }
}
