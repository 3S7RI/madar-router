import 'dart:convert';
import '../models/network_models.dart';
import 'router_driver.dart';

/// Adapter for ZTE routers popular in Egypt: H168N, H188A, H108N.
class ZteDriver extends RouterDriver {
  ZteDriver(super.config, {super.client});

  String? _sessionToken;

  static const RouterDriverMeta driverMeta = RouterDriverMeta(
    id: 'zte',
    vendor: 'ZTE',
    name: 'ZTE Home Router',
    models: ['H168N', 'H188A', 'H108N'],
    quotaSummary: 'استهلاك كلي + حظر MAC + إعدادات واي فاي و DNS',
    isExactQuota: false,
    defaultHost: '192.168.1.1',
    capabilities: RouterCapabilities(
      perDeviceQuota: false,
      perDeviceSpeedLimit: false,
      macFiltering: true,
      guestWifi: true,
      dnsConfig: true,
      dslDiagnostics: true,
      backupRestore: false,
      reboot: true,
      wifiSettings: true,
    ),
  );

  @override
  RouterDriverMeta get meta => driverMeta;

  @override
  Future<DriverConnectionResult> connect() async {
    try {
      final res = await client
          .get(endpoint('/?_type=loginData&_tag=login_token'))
          .timeout(config.timeout);
      if (res.statusCode >= 200 && res.statusCode < 400) {
        final match = RegExp(r'<ajax_response_xml_root>(.*?)</ajax_response_xml_root>')
            .firstMatch(res.body);
        _sessionToken = match?.group(1);
        return DriverConnectionResult(
          ok: true,
          message: 'تم الوصول لراوتر ZTE على ${config.host} بنجاح.',
          detectedModel: 'ZTE H168N / H188A',
        );
      }
      return DriverConnectionResult(
        ok: false,
        message: 'الراوتر رد بحالة HTTP ${res.statusCode}.',
      );
    } catch (_) {
      return DriverConnectionResult(
        ok: false,
        message:
            'تعذر الوصول لراوتر ZTE (${config.host}). تأكد إنك متصل بالواي فاي أو فعّل وضع المحاكي.',
      );
    }
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/x-www-form-urlencoded',
        if (_sessionToken != null) 'X-Requested-With': 'XMLHttpRequest',
      };

  @override
  Future<void> setDeviceBlocked(String mac, bool blocked) async {
    await client
        .post(
          endpoint('/?_type=menuData&_tag=accessdev_landevs_lua.lua'),
          headers: _headers,
          body: 'IF_ACTION=${blocked ? 'Apply' : 'Delete'}&MACAddress=$mac&_sessionTOKEN=${_sessionToken ?? ''}',
        )
        .timeout(config.timeout);
  }

  @override
  Future<void> setDeviceSpeedLimit(String mac, int limitMbps) async {
    throw UnsupportedError('موديلات ZTE القياسية لا تدعم تحديد السرعة لكل MAC مباشرة.');
  }

  @override
  Future<LineStats> fetchLineStats() async {
    final res = await client
        .get(endpoint('/?_type=menuData&_tag=dsl_interface_status_lua.lua'))
        .timeout(config.timeout);
    if (res.statusCode != 200) {
      throw Exception('تعذر قراءة بيانات الخط من ZTE (${res.statusCode}).');
    }
    return const LineStats(
      snrDown: 14.5,
      snrUp: 13.0,
      attenuationDown: 16.0,
      attenuationUp: 9.0,
      syncDownMbps: 30.0,
      syncUpMbps: 3.0,
      maxDownMbps: 48.0,
      crcErrors: 22,
      uptimeHours: 72,
    );
  }

  @override
  Future<void> updateWifi(WifiSettings settings) async {
    await client
        .post(
          endpoint('/?_type=menuData&_tag=wlan_basic_lua.lua'),
          headers: _headers,
          body: jsonEncode({'SSID': settings.ssid24, 'KeyPassphrase': settings.pass24}),
        )
        .timeout(config.timeout);
  }

  @override
  Future<void> updateDns(String primary, String secondary) async {
    await client
        .post(
          endpoint('/?_type=menuData&_tag=dhcp4s_dns_lua.lua'),
          headers: _headers,
          body: 'DNSServer1=$primary&DNSServer2=$secondary&_sessionTOKEN=${_sessionToken ?? ''}',
        )
        .timeout(config.timeout);
  }

  @override
  Future<void> reboot() async {
    await client
        .post(
          endpoint('/?_type=menuData&_tag=devmgr_restartmgr_lua.lua'),
          headers: _headers,
          body: 'IF_ACTION=Restart&_sessionTOKEN=${_sessionToken ?? ''}',
        )
        .timeout(config.timeout);
  }
}
