import '../models/network_models.dart';
import 'router_driver.dart';

/// Built-in realistic Egyptian home router simulator (WE DG8045 / VDSL 30 Mbps).
/// Lets users test every single Madar feature safely without a physical router.
class SimulatorDriver extends RouterDriver {
  SimulatorDriver(super.config, {super.client});

  static const RouterDriverMeta driverMeta = RouterDriverMeta(
    id: 'simulator',
    vendor: 'WE / Demo',
    name: 'محاكي راوتر حي (تجريبي)',
    models: ['WE DG8045 • VDSL 30 Mbps • 200 GB'],
    quotaSummary: 'تجربة كاملة لجميع المميزات (حصة جيجات + فصل تلقائي + فحص خط)',
    isExactQuota: true,
    defaultHost: '192.168.1.1',
    capabilities: RouterCapabilities(
      perDeviceQuota: true,
      perDeviceSpeedLimit: true,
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

  @override
  Future<DriverConnectionResult> connect() async {
    return const DriverConnectionResult(
      ok: true,
      message: 'تم تشغيل وضع المحاكي الحي بنجاح — جاهز للتجربة الكاملة.',
      detectedModel: 'WE DG8045 (Simulator)',
    );
  }

  @override
  Future<void> setDeviceBlocked(String mac, bool blocked) async {}

  @override
  Future<void> setDeviceSpeedLimit(String mac, int limitMbps) async {}

  @override
  Future<LineStats> fetchLineStats() async {
    return const LineStats(
      snrDown: 16.2,
      snrUp: 14.8,
      attenuationDown: 12.4,
      attenuationUp: 7.2,
      syncDownMbps: 30.2,
      syncUpMbps: 3.1,
      maxDownMbps: 54.6,
      crcErrors: 18,
      uptimeHours: 158,
    );
  }

  @override
  Future<void> updateWifi(WifiSettings settings) async {}

  @override
  Future<void> updateDns(String primary, String secondary) async {}

  @override
  Future<void> reboot() async {}
}
