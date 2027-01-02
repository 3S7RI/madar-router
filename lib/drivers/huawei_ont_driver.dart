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
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../models/network_models.dart';
import 'router_driver.dart';

/// WE's Huawei DN8245V (and HG8245 / EG8145 family).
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
    quotaSummary: 'الأجهزة المتصلة، الخط، الاستهلاك الكلي، والحظر',
    isExactQuota: false,
    defaultHost: '192.168.1.1',
    capabilities: RouterCapabilities(
      perDeviceQuota: false,
      perDeviceSpeedLimit: true,
      macFiltering: true,
      guestWifi: false,
      dnsConfig: false,
      dslDiagnostics: true,
      backupRestore: false,
      reboot: true,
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

  // ---- pages and writes

  static const _wifiFilter = 'html/bbsp/wlanmacfilter/wlanmacfilter.asp';
  static const _lanFilter = 'html/bbsp/macfilter/macfilter.asp';
  static const _sec = 'InternetGatewayDevice.X_HW_Security';

  bool _expired(http.Response r) =>
      r.statusCode == 403 ||
      r.statusCode == 302 ||
      r.body.contains('function GetRandCnt') ||
      r.body.contains('/login.asp');

  Future<String> _page(String path) async {
    final r = await client
        .get(_uri('/$path'), headers: _headers)
        .timeout(config.timeout);
    if (_expired(r) || r.statusCode >= 400) {
      throw Exception('الراوتر ما فتحش الصفحة المطلوبة (${r.statusCode}).');
    }
    return r.body;
  }

  static String? _var(String text, String name) =>
      RegExp('var\\s+$name\\s*=\\s*["\']?(\\w*)').firstMatch(text)?.group(1);

  static String _mac(String s) => s.toUpperCase().replaceAll('-', ':');

  static bool _isMac(String s) =>
      RegExp(r'^([0-9A-F]{2}:){5}[0-9A-F]{2}$').hasMatch(s);

  Future<_Filter> _filter(String page) async {
    final t = await _page(page);
    final wifi = page == _wifiFilter;
    final enable = _var(t, 'enableFilter');
    final mode = _var(t, 'Mode');
    final at = wifi ? 3 : 1;
    return _Filter(
      wifi: wifi,
      page: page,
      understood: (enable == '0' || enable == '1') && (mode == '0' || mode == '1'),
      enabled: enable == '1',
      allowMode: mode == '1',
      rules: [
        for (final a in objects(t, ['stMacFilter']))
          if (a.length > at && _isMac(_mac(a[at])))
            (path: a[0], ssid: wifi ? a[1] : '', mac: _mac(a[at])),
      ],
    );
  }

  Future<void> _write(String verb, String page, String query, Map<String, String> fields) async {
    final html = await _page(page);
    var token = RegExp(r'id="hwonttoken"[^>]*value="([0-9a-fA-F]+)"').firstMatch(html)?.group(1) ??
        RegExp(r'value="([0-9a-fA-F]+)"[^>]*id="hwonttoken"').firstMatch(html)?.group(1);
    token ??= (await _post('/html/ssmp/common/GetRandToken.asp')).body.replaceAll('ï»¿', '').trim();
    final dir = page.substring(0, page.lastIndexOf('/'));
    final q = [if (query.isNotEmpty) query, 'RequestFile=$page'].join('&');
    final r = await client.post(
      _uri('/$dir/$verb.cgi?$q'),
      headers: {..._headers, 'Referer': '$_scheme://${config.host}/$page'},
      body: {...fields, 'x.X_HW_Token': token},
    ).timeout(const Duration(seconds: 35));
    if (_expired(r) || r.statusCode >= 400) {
      throw Exception('الراوتر رفض العملية (${r.statusCode}).');
    }
  }

  Future<Set<String>> _blockedMacs() async {
    final out = <String>{};
    for (final page in const [_wifiFilter, _lanFilter]) {
      try {
        final f = await _filter(page);
        if (f.enabled && !f.allowMode) out.addAll(f.rules.map((r) => r.mac));
      } catch (_) {
        // This firmware may not have one of the two pages.
      }
    }
    return out;
  }

  Future<List<NetworkDevice>> _devices() async {
    final res = await _post('/html/bbsp/common/GetLanUserDevInfo.asp');
    final signals = <String, int>{};
    try {
      final st = await _post('/html/amp/wlaninfo/getassociateddeviceinfo.asp');
      for (final a in objects(st.body, ['stAssociatedDevice'])) {
        final dbm = a.length > 5 ? int.tryParse(a[5].trim()) : null;
        if (dbm != null && dbm < 0) {
          signals[_mac(a[1])] = ((dbm + 90) * 2).clamp(0, 100).toInt();
        }
      }
    } catch (_) {
      // Signal strength is optional.
    }
    final blocked = await _blockedMacs();
    final byMac = <String, NetworkDevice>{};
    NetworkDevice device(String mac, String name, String ip, bool online) => NetworkDevice(
          mac: mac,
          name: name.isEmpty ? 'جهاز $mac' : name,
          vendor: '',
          kind: DeviceKind.phone,
          ip: ip,
          memberId: null,
          online: online,
          blocked: blocked.contains(mac),
          unknown: true,
          signal: signals[mac] ?? 0,
          downMbps: 0,
          usedGB: 0,
          limitMbps: 0,
        );
    for (final a in objects(res.body, ['USERDevice', 'USERDeviceNew'])) {
      if (a.length < 7) continue;
      final mac = _mac(a[2]);
      if (!_isMac(mac)) continue;
      // The router also remembers devices that are not connected now.
      final online = a[6].toLowerCase() == 'online';
      if (!online && (byMac[mac]?.online ?? false)) continue;
      final host = a.length > 9 && a[9] != '--' ? a[9].trim() : '';
      byMac[mac] = device(mac, host, a[1], online);
    }
    for (final mac in blocked) {
      byMac.putIfAbsent(mac, () => device(mac, '', '', false));
    }
    return byMac.values.toList();
  }

  /// The router's own Wi-Fi settings, from the page its web UI reads. The page
  /// names its own fields, so they are looked up by name instead of by
  /// position; a firmware that keeps the key out of the page reports nothing
  /// here, and then nothing is shown.
  Future<({String? ssid, String? psk, bool? hidden, bool? enabled})?> _wlan() async {
    String? ssid;
    String? psk;
    bool? hidden;
    bool? enabled;
    for (final path in const [
      'html/bbsp/wlanbasic/wlanbasic.asp',
      'html/ssmp/wlan/wlanbasic.asp',
      'html/bbsp/wlan/wlanbasic.asp',
    ]) {
      String text;
      try {
        text = await _page(path);
      } catch (_) {
        continue;
      }
      // Fields the page declares as constructor parameters, then form inputs,
      // then plain script variables: whichever this firmware uses. A field is
      // looked for by its exact name first, so "ssid" cannot pick up "HideSSID".
      String? field(List<String> names, {bool exact = false}) {
        final key = names.join('|');
        bool hits(String k) => exact ? names.contains(k) : names.any(k.contains);
        for (final ctor in const [
          'stWlanBasicPara',
          'stWlanBasic',
          'WlanBasicPara',
          'stWlanBasicInfo',
        ]) {
          for (final row in records(text, ctor)) {
            for (final e in row.entries) {
              if (!hits(e.key.toLowerCase())) continue;
              final v = e.value.trim();
              if (v.isNotEmpty && v != '--') return v;
            }
          }
        }
        final input = RegExp(
          '(?:name|id)="(?:$key)"[^>]*?value="([^"]*)"',
          caseSensitive: false,
        ).firstMatch(text);
        if (input != null) return input.group(1)!.trim();
        final flipped = RegExp(
          'value="([^"]*)"[^>]*?(?:name|id)="(?:$key)"',
          caseSensitive: false,
        ).firstMatch(text);
        if (flipped != null) return flipped.group(1)!.trim();
        for (final name in names) {
          final v = RegExp(
            'var\\s+$name\\s*=\\s*["\']([^"\']*)["\']',
            caseSensitive: false,
          ).firstMatch(text);
          if (v != null) return v.group(1)!.trim();
        }
        return null;
      }

      bool usable(String? v) =>
          v != null &&
          v.isNotEmpty &&
          v != '0' &&
          v != '1' &&
          v != '--' &&
          v.toLowerCase() != 'true' &&
          v.toLowerCase() != 'false';

      final name = field(const ['ssid'], exact: true) ??
          field(const ['ssidname', 'wlanssid'], exact: true);
      final key = field(const [
        'wpapresharedkey',
        'wpapskkey',
        'pskkey',
        'presharedkey',
        'wpapsk',
        'passphrase',
        'wpakey',
      ]);
      // A name is a name and a key is a key: anything that cannot be one is
      // thrown away rather than shown.
      if (usable(name) && name!.length <= 32) ssid ??= name;
      if (usable(key) && key!.length >= 8 && key.length <= 63) psk ??= key;
      final hide = field(const ['hidessid', 'ssidhide', 'ssidbroadcast', 'ssidadvertisement']);
      if (hide != null) {
        hidden ??= hide == '1' || hide.toLowerCase() == 'true';
      }
      final on = field(const ['wlanenable', 'wlaneenable', 'enable'], exact: true);
      if (on != null && (on == '0' || on == '1')) enabled ??= on == '1';
      // Another page can still hold the key when this one only had the name.
      if (ssid != null && psk != null) break;
    }
    if (ssid == null && psk == null && hidden == null && enabled == null) {
      return null;
    }
    return (ssid: ssid, psk: psk, hidden: hidden, enabled: enabled);
  }

  /// The Wi-Fi form the router itself serves, when it serves one this app can
  /// write back to: the page, the object path, and the two fields that carry
  /// the network name and its key. Null when the firmware does not give us all
  /// three, and then the app offers no way to change the Wi-Fi at all.
  Future<({String page, String path})?> _wlanForm() async {
    for (final page in const [
      'html/bbsp/wlanbasic/wlanbasic.asp',
      'html/ssmp/wlan/wlanbasic.asp',
      'html/bbsp/wlan/wlanbasic.asp',
    ]) {
      String text;
      try {
        text = await _page(page);
      } catch (_) {
        continue;
      }
      final path = RegExp(r'InternetGatewayDevice[.\w]*WLANConfiguration\.\d+')
          .firstMatch(text)
          ?.group(0);
      if (path == null) continue;
      // The page must also carry the two values, or there is nothing to write.
      final name = RegExp(r'new\s+stWlanBasicPara\s*\(', caseSensitive: false)
          .hasMatch(text);
      if (!name) continue;
      return (page: page, path: path);
    }
    return null;
  }

  /// The DNS servers the router itself is set to, when its pages say. Null
  /// means it did not say, and the screen shows that instead of a guess.
  Future<List<String>?> _dns() async {
    for (final page in const [
      'html/bbsp/lanipv4/lanipv4.asp',
      'html/bbsp/wanipv4/wanipv4.asp',
      'html/bbsp/lan/lan.asp',
    ]) {
      String text;
      try {
        text = await _page(page);
      } catch (_) {
        continue;
      }
      final found = <String>[];
      for (final ctor in const [
        'stLanDhcpCfg',
        'stDhcpCfg',
        'stWanIpv4',
        'stWanCfg',
      ]) {
        for (final row in records(text, ctor)) {
          for (final e in row.entries) {
            final k = e.key.toLowerCase();
            if (!k.contains('dns')) continue;
            final v = e.value.trim();
            if (!RegExp(r'^(\d{1,3}\.){3}\d{1,3}$').hasMatch(v)) continue;
            if (v == '0.0.0.0') continue;
            if (!found.contains(v)) found.add(v);
          }
        }
      }
      if (found.isNotEmpty) return found;
    }
    return null;
  }

  /// Total bytes (down, up) since the router started, or null if it has none.
  Future<(int, int)?> _wan() async {
    try {
      final t = await _page('html/bbsp/waninfo/waninfo_tedata.asp');
      var rx = 0, tx = 0;
      for (final a in objects(t, ['WANStats'])) {
        if (a.length < 7) continue;
        tx += int.tryParse(a[2].trim()) ?? 0;
        rx += int.tryParse(a[6].trim()) ?? 0;
      }
      return rx == 0 && tx == 0 ? null : (rx, tx);
    } catch (_) {
      return null;
    }
  }

  bool _monitoring = false;

  /// Reads only the traffic counters, keeping the session open between calls.
  /// Returns null when they cannot be read; a refused sign-in is not retried.
  Future<(int, int)?> counters() async {
    if (!_monitoring) {
      if (await _login() != null) throw Exception('sign-in refused');
      _monitoring = true;
    }
    final v = await _wan();
    if (v == null) _monitoring = false;
    return v;
  }

  Future<void> close() async {
    if (_monitoring) await _logout();
    _monitoring = false;
    dispose();
  }

  Future<void> _block(String mac, bool blocked) async {
    final pages = <_Filter>[];
    for (final page in const [_wifiFilter, _lanFilter]) {
      try {
        pages.add(await _filter(page));
      } catch (_) {}
    }
    if (pages.isEmpty) throw Exception('مقدرتش أفتح صفحة الحظر في الراوتر.');
    if (!blocked) {
      for (final f in pages) {
        final mine = f.rules.where((r) => r.mac == mac).toList();
        if (mine.isEmpty) continue;
        await _write('del', f.page, 'x=$_sec.${f.wifi ? 'WLANMacFilter' : 'MacFilter'}',
            {for (final r in mine) r.path: ''});
      }
      if ((await _blockedMacs()).contains(mac)) throw Exception('الراوتر لسه حاظر الجهاز.');
      return;
    }
    // Check everything before the first write, so a refusal changes nothing.
    for (final f in pages) {
      if (!f.understood) throw Exception('مقدرتش أقرا إعداد الحظر، فما غيرتش حاجة.');
      if (f.allowMode) {
        throw Exception('فلتر الراوتر على وضع "السماح لقايمة بس". غيره من صفحة الراوتر الأول.');
      }
      if (!f.enabled && f.rules.any((r) => r.mac != mac)) {
        throw Exception('فيه قايمة حظر قديمة مقفولة في الراوتر. امسحها من صفحته الأول.');
      }
    }
    for (final f in pages) {
      final target = 'x=$_sec.${f.wifi ? 'WLANMacFilter' : 'MacFilter'}';
      // Wi-Fi rules are per network: instance 1 is 2.4 GHz, 5 is 5 GHz.
      for (final ssid in f.wifi ? const ['SSID-1', 'SSID-5'] : const ['']) {
        if (f.rules.any((r) => r.mac == mac && r.ssid == ssid)) continue;
        await _write('add', f.page, target, {
          'x.SourceMACAddress': mac,
          if (f.wifi) ...{'x.DeviceName': 'Madar', 'x.SSIDName': ssid, 'x.Enable': '1'},
          if (!f.wifi) 'x.DeviceAlias': 'Madar',
        });
      }
      if (!f.enabled) {
        await _write('set', f.page, 'x=$_sec',
            {'x.${f.wifi ? 'WlanMacFilterRight' : 'MacFilterRight'}': '1'});
      }
    }
    if (!(await _blockedMacs()).contains(mac)) {
      throw Exception('الراوتر قبل الطلب بس ما حفظش الحظر.');
    }
  }

  // ---- speed limits (the router's QoS page)

  static const _qosPage = 'html/bbsp/qosconfig/qosconfig.asp';
  static const _queue = 'InternetGatewayDevice.QueueManagement';

  Future<_Qos> _qos() async {
    final t = await _page(_qosPage);
    final info = objects(t, ['QosSmartEnableInfo']);
    final band = info.isEmpty ? <String>[] : info.first;
    int n(int i) => i < band.length ? (int.tryParse(band[i].trim()) ?? 0) : 0;
    return _Qos(
      noCeiling: _var(t, 'QosBandLimitFlag') == '1',
      understood: band.length > 1 && (band[1] == '0' || band[1] == '1'),
      enabled: band.length > 1 && band[1] == '1',
      upKbps: n(2),
      downKbps: n(3),
      policers: [
        for (final a in objects(t, ['QosSmartRateItem']))
          if (a.length >= 4 && a[0].isNotEmpty)
            (id: a[0].split('.').last, peak: int.tryParse(a[2].trim()) ?? 0, on: a[3] == '1'),
      ],
      rules: [
        for (final a in objects(t, ['QosSmartItem']))
          if (a.length >= 19 && a[0].isNotEmpty)
            (path: a[0], policer: a[16], src: _mac(a[17]), dst: _mac(a[18])),
      ],
    );
  }

  /// Download limit in Mbps per MAC, or null if this account cannot see them.
  Future<Map<String, int>?> _limits() async {
    try {
      final q = await _qos();
      final rate = {for (final p in q.policers) p.id: p.peak ~/ 1000000};
      return {
        for (final r in q.rules)
          if ((rate[r.policer] ?? 0) > 0) (_isMac(r.dst) ? r.dst : r.src): rate[r.policer]!,
      };
    } catch (_) {
      return null;
    }
  }

  /// A policer of its own: two devices on one would share its speed.
  Future<String> _policer(int bps) async {
    Future<String?> free() async {
      final q = await _qos();
      for (final p in q.policers) {
        if (p.on && p.peak == bps && !q.rules.any((r) => r.policer == p.id)) return p.id;
      }
      return null;
    }

    final spare = await free();
    if (spare != null) return spare;
    await _write('add', _qosPage, 'y=$_queue.Policer', {
      'y.CommittedRate': '$bps',
      'y.CommittedBurstSize': '$bps',
      'y.PeakRate': '$bps',
      'y.PeakBurstSize': '$bps',
      'y.PolicerEnable': '1',
    });
    final id = await free();
    if (id == null) throw Exception('الراوتر ما حفظش حد السرعة.');
    return id;
  }

  Future<void> _limitTo(String policer, String field, String mac) =>
      _write('add', _qosPage, 'x=$_queue.Classification', {
        'x.X_HW_Dircetion': 'inbound',
        'x.ClassInterface': 'ALLLAN',
        'x.SourceMACAddress': '',
        'x.DestMACAddress': '',
        'x.DestIP': '',
        'x.DestMask': '',
        'x.SourceIP': '',
        'x.SourceMask': '',
        'x.Protocol': '-1',
        'x.DestPort': '-1',
        'x.DestPortRangeMax': '-1',
        'x.SourcePort': '-1',
        'x.SourcePortRangeMax': '-1',
        'x.DSCPMark': '-1',
        'x.EthernetPriorityMark': '-1',
        'x.X_HW_OutHardwareQueue': '0',
        'x.ClassPolicer': policer,
        'x.$field': mac,
      });

  Future<void> _limit(String mac, int mbps) async {
    final _Qos q;
    try {
      q = await _qos();
    } catch (_) {
      throw Exception('الراوتر مش فاتح صفحة تحديد السرعة للحساب ده.');
    }
    final old = q.rules.where((r) => r.src == mac || r.dst == mac).toList();
    if (mbps > 0 && !(q.enabled && (q.noCeiling || (q.upKbps > 0 && q.downKbps > 0)))) {
      if (!q.understood) throw Exception('مقدرتش أقرا إعداد السرعة، فما غيرتش حاجة.');
      if (!q.enabled &&
          q.rules.any((r) => r.src != mac && r.dst != mac && (int.tryParse(r.policer) ?? -1) >= 0)) {
        throw Exception('فيه قواعد سرعة قديمة مقفولة في الراوتر. امسحها من صفحته الأول.');
      }
      final line = await _line();
      if (line == null || line.syncDownMbps <= 0 || line.syncUpMbps <= 0) {
        throw Exception('محتاج سرعة الخط ومقدرتش أقراها.');
      }
      // The whole house shares this ceiling, so use the most the line can reach.
      final down = line.maxDownMbps > line.syncDownMbps ? line.maxDownMbps : line.syncDownMbps;
      await _write('set', _qosPage, 'z=$_queue', {
        'z.X_HW_Bandwidth': '${(line.syncUpMbps * 1000).round()}',
        'z.X_HW_Down_Bandwidth': '${(down * 1000).round()}',
      });
    }
    if (old.isNotEmpty) {
      await _write('del', _qosPage, '', {for (final r in old) r.path: ''});
    }
    if (mbps > 0) {
      for (final field in const ['DestMACAddress', 'SourceMACAddress']) {
        await _limitTo(await _policer(mbps * 1000000), field, mac);
      }
    }
    final has = (await _qos()).rules.any((r) => r.src == mac || r.dst == mac);
    if (has != (mbps > 0)) throw Exception('الراوتر قبل الطلب بس ما حفظش حد السرعة.');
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
    (int, int)? wan;
    ({String? ssid, String? psk, bool? hidden, bool? enabled})? wlan;
    List<String>? dns;
    ({String page, String path})? form;
    try {
      final err = await _login();
      if (err != null) return RouterSnapshot(errors: [err]);
      devices = await _devices();
      final limits = await _limits();
      if (limits != null) {
        for (final d in devices) {
          d.limitMbps = limits[d.mac] ?? 0;
        }
      }
      line = await _line();
      wan = await _wan();
      wlan = await _wlan();
      dns = await _dns();
      form = await _wlanForm();
    } catch (e) {
      errors.add('القراءة من الراوتر وقفت في النص. جرّب تحديث تاني.');
    }
    await _logout();
    if (devices.isEmpty) errors.add('الراوتر ما طلّعش قائمة أجهزة.');
    if (line == null) errors.add('الراوتر ما طلّعش بيانات خط DSL.');
    return RouterSnapshot(
      model: 'Huawei DN8245V',
      devices: devices,
      lineStats: line,
      ssid: wlan?.ssid,
      wifiPass: wlan?.psk,
      wifiWritable: form != null,
      dnsServers: dns,
      hidden24: wlan?.hidden,
      enabled24: wlan?.enabled,
      wanDownBytes: wan?.$1,
      wanUpBytes: wan?.$2,
      errors: errors,
    );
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
  Future<void> setDeviceBlocked(String mac, bool blocked) async {
    final err = await _login();
    if (err != null) throw Exception(err);
    try {
      await _block(_mac(mac), blocked);
    } finally {
      await _logout();
    }
  }

  @override
  Future<void> setDeviceSpeedLimit(String mac, int limitMbps) async {
    final err = await _login();
    if (err != null) throw Exception(err);
    try {
      await _limit(_mac(mac), limitMbps);
    } finally {
      await _logout();
    }
  }

  /// Writes the two values the user changed, and nothing else. Anything the
  /// app did not read is left exactly as the router has it, so a field this
  /// app never saw cannot be cleared by a write it did not mean to make. The
  /// caller reads the router again afterwards and only calls it saved when the
  /// router reports the new value.
  @override
  Future<void> updateWifi(WifiSettings settings) async {
    final form = await _wlanForm();
    if (form == null) {
      throw UnsupportedError(
          'الراوتر ده مش بيسمح لمدار يغيّر إعدادات الواي فاي.');
    }
    if (settings.ssid24.trim().isEmpty) {
      throw Exception('اسم الشبكة ما ينفعش يبقى فاضي.');
    }
    if (settings.pass24.length < 8) {
      throw Exception('باسورد الواي فاي لازم 8 حروف على الأقل.');
    }
    final err = await _login();
    if (err != null) throw Exception(err);
    try {
      await _write('set', form.page, 'x=${form.path}', {
        '${form.path}.SSID': settings.ssid24.trim(),
        '${form.path}.PreSharedKey.1.KeyPassphrase': settings.pass24,
        '${form.path}.PreSharedKey.1.PreSharedKey': settings.pass24,
      });
    } finally {
      await _logout();
    }
  }

  @override
  Future<void> updateDns(String primary, String secondary) async => _readOnly();

  @override
  Future<void> reboot() async {
    const page = 'html/ssmp/devicemanagement/devicemanagement.asp';
    final err = await _login();
    if (err != null) throw Exception(err);
    try {
      await _page(page); // the router is there and this account may open it
      try {
        await _write('set', page,
            'x=InternetGatewayDevice.X_HW_DEBUG.SMP.DM.ResetBoard', {});
      } on SocketException {
        // It hung up because it is restarting.
      } on TimeoutException {
        // Same.
      } on http.ClientException {
        // Same.
      }
    } finally {
      await _logout();
    }
  }
}

class _Filter {
  const _Filter({
    required this.wifi,
    required this.page,
    required this.understood,
    required this.enabled,
    required this.allowMode,
    required this.rules,
  });

  final bool wifi;
  final String page;
  final bool understood;
  final bool enabled;
  final bool allowMode;
  final List<({String path, String ssid, String mac})> rules;
}

class _Qos {
  const _Qos({
    required this.noCeiling,
    required this.understood,
    required this.enabled,
    required this.upKbps,
    required this.downKbps,
    required this.policers,
    required this.rules,
  });

  final bool noCeiling, understood, enabled;
  final int upKbps, downKbps;
  final List<({String id, int peak, bool on})> policers;
  final List<({String path, String policer, String src, String dst})> rules;
}
