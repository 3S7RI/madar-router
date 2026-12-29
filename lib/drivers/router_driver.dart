import 'package:http/http.dart' as http;
import '../models/network_models.dart';
import 'generic_driver.dart';
import 'huawei_driver.dart';
import 'huawei_ont_driver.dart';
import 'mikrotik_driver.dart';
import 'openwrt_driver.dart';
import 'simulator_driver.dart';
import 'zte_driver.dart';

class DriverConnectionResult {
  const DriverConnectionResult({
    required this.ok,
    required this.message,
    this.detectedModel,
  });

  final bool ok;
  final String message;
  final String? detectedModel;
}

class RouterConnectionConfig {
  const RouterConnectionConfig({
    required this.host,
    required this.username,
    required this.password,
    this.timeout = const Duration(seconds: 4),
  });

  final String host;
  final String username;
  final String password;
  final Duration timeout;
}

abstract class RouterDriver {
  RouterDriver(this.config, {http.Client? client})
      : client = client ?? http.Client();

  final RouterConnectionConfig config;
  final http.Client client;

  RouterDriverMeta get meta;

  Uri endpoint(String path) =>
      Uri.parse('http://${config.host}${path.startsWith('/') ? path : '/$path'}');

  Future<DriverConnectionResult> connect();

  /// Log in and read real data. Default: unsupported.
  Future<RouterSnapshot> fetchSnapshot() async => const RouterSnapshot(
        errors: ['الدرايفر ده لسه ما بيقراش بيانات حقيقية من الراوتر.'],
      );

  Future<void> setDeviceBlocked(String mac, bool blocked);

  Future<void> setDeviceSpeedLimit(String mac, int limitMbps);

  Future<LineStats> fetchLineStats();

  Future<void> updateWifi(WifiSettings settings);

  Future<void> updateDns(String primary, String secondary);

  Future<void> reboot();

  void dispose() {
    client.close();
  }
}

class DriverRegistry {
  static final List<RouterDriverMeta> catalog = [
    SimulatorDriver.driverMeta,
    HuaweiDriver.driverMeta,
    HuaweiOntDriver.driverMeta,
    ZteDriver.driverMeta,
    OpenWrtDriver.driverMeta,
    MikroTikDriver.driverMeta,
    ...egyptRouterProfiles,
  ];

  static RouterDriverMeta metaById(String id) {
    return catalog.firstWhere(
      (m) => m.id == id,
      orElse: () => SimulatorDriver.driverMeta,
    );
  }

  static RouterDriver create(String id, RouterConnectionConfig config) {
    return switch (id) {
      'huawei' => HuaweiDriver(config),
      'huawei-ont' => HuaweiOntDriver(config),
      'zte' => ZteDriver(config),
      'openwrt' => OpenWrtDriver(config),
      'mikrotik' => MikroTikDriver(config),
      'simulator' => SimulatorDriver(config),
      _ => GenericRouterDriver(config, profile: metaById(id)),
    };
  }
}
