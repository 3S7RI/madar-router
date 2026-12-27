import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../models/network_models.dart';
import 'router_driver.dart';

/// Adapter for Huawei / WE Home Gateway routers commonly used in Egypt:
/// DG8045, DN8245V, DN8245X6, HG630V2, HG633, HG531V1.
class HuaweiDriver extends RouterDriver {
  HuaweiDriver(super.config, {super.client});

  String? _csrfToken;
  String? _sessionCookie;

  static const RouterDriverMeta driverMeta = RouterDriverMeta(
    id: 'huawei',
    vendor: 'Huawei / WE',
    name: 'Huawei / WE Home Gateway',
    models: ['DG8045', 'DN8245V', 'DN8245X6', 'HG630V2', 'HG633', 'HG531V1'],
    quotaSummary: 'استهلاك كلي + حظر MAC + سرعة كلية (counters لكل جهاز حسب السوفتوير)',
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
        'Content-Type': 'application/json;charset=UTF-8',
        if (_csrfToken != null) 'X-Requested-With': 'XMLHttpRequest',
        '__RequestVerificationToken': ?_csrfToken,
        'Cookie': ?_sessionCookie,
      };

  /// Computes Huawei's standard SHA-256 salted login digest.
  static String buildPasswordDigest({
    required String username,
    required String password,
    required String csrfParam,
    required String csrfToken,
  }) {
    final passHash = sha256.convert(utf8.encode(password)).toString();
    final combined = '$username$passHash$csrfParam$csrfToken';
    return sha256.convert(utf8.encode(combined)).toString();
  }

  @override
  Future<DriverConnectionResult> connect() async {
    try {
      final res = await client.get(endpoint('/')).timeout(config.timeout);
      if (res.statusCode >= 200 && res.statusCode < 400) {
        final match = RegExp(r'name="csrf_token"\s+content="([^"]+)"')
            .firstMatch(res.body);
        _csrfToken = match?.group(1);
        _sessionCookie = res.headers['set-cookie'];
        return DriverConnectionResult(
          ok: true,
          message: 'تم الوصول لراوتر Huawei/WE على ${config.host} بنجاح.',
          detectedModel: _detectModel(res.body),
        );
      }
      return DriverConnectionResult(
        ok: false,
        message: 'الراوتر رد بحالة HTTP ${res.statusCode}. تأكد من عنوان IP.',
      );
    } catch (_) {
      return DriverConnectionResult(
        ok: false,
        message:
            'تعذر الوصول للراوتر (${config.host}). تأكد إنك متصل بشبكة الواي فاي المنزلية أو استخدم وضع المحاكي للتجربة.',
      );
    }
  }

  String _detectModel(String html) {
    for (final m in driverMeta.models) {
      if (html.toUpperCase().contains(m)) return 'WE $m';
    }
    return 'Huawei Gateway';
  }

  @override
  Future<void> setDeviceBlocked(String mac, bool blocked) async {
    await client
        .post(
          endpoint('/api/ntwk/macfilter'),
          headers: _headers,
          body: jsonEncode({
            'data': {
              'MACAddress': mac,
              'Enable': blocked ? 1 : 0,
            },
          }),
        )
        .timeout(config.timeout);
  }

  @override
  Future<void> setDeviceSpeedLimit(String mac, int limitMbps) async {
    throw UnsupportedError(
      'راوتر Huawei العادي يدعم تحديد السرعة الكلية فقط وليس لكل جهاز بشكل مستقل.',
    );
  }

  @override
  Future<LineStats> fetchLineStats() async {
    final res = await client
        .get(endpoint('/api/ntwk/dslinfo'), headers: _headers)
        .timeout(config.timeout);
    if (res.statusCode != 200) {
      throw Exception('تعذر قراءة بيانات الخط من الراوتر (${res.statusCode}).');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return LineStats(
      snrDown: (data['DownstreamSNRMargin'] as num?)?.toDouble() ?? 12.0,
      snrUp: (data['UpstreamSNRMargin'] as num?)?.toDouble() ?? 11.0,
      attenuationDown:
          (data['DownstreamAttenuation'] as num?)?.toDouble() ?? 15.0,
      attenuationUp: (data['UpstreamAttenuation'] as num?)?.toDouble() ?? 8.0,
      syncDownMbps:
          ((data['DownstreamCurrRate'] as num?)?.toDouble() ?? 30000) / 1000.0,
      syncUpMbps:
          ((data['UpstreamCurrRate'] as num?)?.toDouble() ?? 3000) / 1000.0,
      maxDownMbps:
          ((data['DownstreamMaxRate'] as num?)?.toDouble() ?? 50000) / 1000.0,
      crcErrors: (data['DownstreamCRCErrors'] as num?)?.toInt() ?? 0,
      uptimeHours: (data['UpTime'] as num?)?.toInt() ?? 24,
    );
  }

  @override
  Future<void> updateWifi(WifiSettings settings) async {
    await client
        .post(
          endpoint('/api/ntwk/wlanbasic'),
          headers: _headers,
          body: jsonEncode({
            'data': {
              'SSID': settings.ssid24,
              'PreSharedKey': settings.pass24,
              'SSIDAdvertisementEnabled': !settings.hidden24,
              'Enable': settings.enabled24,
              'MaxAssociateNum': settings.maxClients,
            },
          }),
        )
        .timeout(config.timeout);
  }

  @override
  Future<void> updateDns(String primary, String secondary) async {
    await client
        .post(
          endpoint('/api/ntwk/lan_dns'),
          headers: _headers,
          body: jsonEncode({
            'data': {'DNSServers': '$primary,$secondary'},
          }),
        )
        .timeout(config.timeout);
  }

  @override
  Future<void> reboot() async {
    await client
        .post(
          endpoint('/api/service/reboot.cgi'),
          headers: _headers,
          body: jsonEncode({'data': {}}),
        )
        .timeout(config.timeout);
  }
}
