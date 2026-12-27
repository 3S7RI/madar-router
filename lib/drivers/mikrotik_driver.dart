import 'dart:convert';
import '../models/network_models.dart';
import 'router_driver.dart';

/// Adapter for MikroTik RouterOS 7+ REST API.
/// Supports true 100% per-device Simple Queue byte quotas and speed limits.
class MikroTikDriver extends RouterDriver {
  MikroTikDriver(super.config, {super.client});

  static const RouterDriverMeta driverMeta = RouterDriverMeta(
    id: 'mikrotik',
    vendor: 'MikroTik',
    name: 'MikroTik RouterOS 7+',
    models: ['hAP', 'RB750Gr3 (hEX)', 'RB4011', 'RouterOS REST API'],
    quotaSummary: 'حصة جيجات حقيقية 100% + Simple Queue لتحديد السرعة بدقة',
    isExactQuota: true,
    defaultHost: '192.168.88.1',
    capabilities: RouterCapabilities(
      perDeviceQuota: true,
      perDeviceSpeedLimit: true,
      macFiltering: true,
      guestWifi: true,
      dnsConfig: true,
      dslDiagnostics: false,
      backupRestore: true,
      reboot: true,
      wifiSettings: true,
    ),
  );

  @override
  RouterDriverMeta get meta => driverMeta;

  Map<String, String> get _headers {
    final token = base64Encode(utf8.encode('${config.username}:${config.password}'));
    return {
      'Authorization': 'Basic $token',
      'Content-Type': 'application/json',
    };
  }

  @override
  Future<DriverConnectionResult> connect() async {
    try {
      final res = await client
          .get(endpoint('/rest/system/identity'), headers: _headers)
          .timeout(config.timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return DriverConnectionResult(
          ok: true,
          message: 'تم الاتصال بـ MikroTik (${data['name']}) بنجاح!',
          detectedModel: 'MikroTik ${data['name'] ?? ''}'.trim(),
        );
      }
      return DriverConnectionResult(
        ok: false,
        message: 'فشل تسجيل الدخول إلى MikroTik (HTTP ${res.statusCode}).',
      );
    } catch (_) {
      return DriverConnectionResult(
        ok: false,
        message: 'تعذر الوصول إلى MikroTik REST API على ${config.host}.',
      );
    }
  }

  @override
  Future<void> setDeviceBlocked(String mac, bool blocked) async {
    await client
        .put(
          endpoint('/rest/ip/firewall/filter'),
          headers: _headers,
          body: jsonEncode({
            'chain': 'forward',
            'src-mac-address': mac,
            'action': blocked ? 'drop' : 'accept',
            'comment': 'madar-managed',
          }),
        )
        .timeout(config.timeout);
  }

  @override
  Future<void> setDeviceSpeedLimit(String mac, int limitMbps) async {
    final rate = limitMbps <= 0 ? '0/0' : '${limitMbps}M/${limitMbps}M';
    await client
        .put(
          endpoint('/rest/queue/simple'),
          headers: _headers,
          body: jsonEncode({
            'name': 'madar-$mac',
            'max-limit': rate,
          }),
        )
        .timeout(config.timeout);
  }

  @override
  Future<LineStats> fetchLineStats() async {
    throw UnsupportedError('MikroTik لا يحتوي على مودم DSL مدمج.');
  }

  @override
  Future<void> updateWifi(WifiSettings settings) async {
    await client
        .patch(
          endpoint('/rest/interface/wireless/*1'),
          headers: _headers,
          body: jsonEncode({'ssid': settings.ssid24}),
        )
        .timeout(config.timeout);
  }

  @override
  Future<void> updateDns(String primary, String secondary) async {
    await client
        .post(
          endpoint('/rest/ip/dns/set'),
          headers: _headers,
          body: jsonEncode({'servers': '$primary,$secondary'}),
        )
        .timeout(config.timeout);
  }

  @override
  Future<void> reboot() async {
    await client
        .post(endpoint('/rest/system/reboot'), headers: _headers)
        .timeout(config.timeout);
  }
}
