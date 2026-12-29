import '../models/network_models.dart';
import 'router_driver.dart';

/// Profile-based driver covering the router families sold / issued in Egypt:
/// WE, Vodafone Egypt, Orange Egypt and e& Egypt (Etisalat) gateways, plus
/// retail brands (TP-Link, D-Link, Tenda, Nokia fiber, Technicolor, ...).
///
/// Most of these firmwares expose a web admin panel but no stable public API,
/// so this driver probes the panel, detects the model from the page, and
/// reports capabilities honestly. Exact per-device quota still needs
/// OpenWrt / MikroTik or an intermediary device.
class GenericRouterDriver extends RouterDriver {
  GenericRouterDriver(super.config, {required this.profile, super.client});

  final RouterDriverMeta profile;

  @override
  RouterDriverMeta get meta => profile;

  @override
  Future<DriverConnectionResult> connect() async {
    const paths = ['/', '/login.html', '/login.htm', '/cgi-bin/luci'];
    for (final path in paths) {
      try {
        final res = await client.get(endpoint(path)).timeout(config.timeout);
        if (res.statusCode >= 200 && res.statusCode < 500) {
          // Reaching the page is not a sign-in: the password was not checked.
          return DriverConnectionResult(
            ok: false,
            message:
                'وصلت لصفحة الراوتر على ${config.host}، بس الموديل ده لسه مش مدعوم.',
            detectedModel: _detectModel(res.body),
          );
        }
      } catch (_) {
        // Try the next known login path for this family.
      }
    }
    return DriverConnectionResult(
      ok: false,
      message:
          'تعذر الوصول لراوتر ${profile.vendor} (${config.host}). تأكد إنك متصل بشبكة الواي فاي المنزلية وعنوان الراوتر صحيح.',
    );
  }

  String _detectModel(String html) {
    final upper = html.toUpperCase();
    for (final m in profile.models) {
      final token = m.split(' ').first.toUpperCase();
      if (token.length >= 4 && upper.contains(token)) return m;
    }
    final title = RegExp(r'<title>([^<]{2,60})</title>', caseSensitive: false)
        .firstMatch(html)
        ?.group(1)
        ?.trim();
    if (title != null && title.isNotEmpty) return title;
    return profile.vendor;
  }

  Never _unsupported(String what) => throw UnsupportedError(
        '$what غير متاح مباشرة على راوتر ${profile.vendor} من الواجهة الحالية؛ '
        'استخدم لوحة الراوتر أو OpenWrt/MikroTik للتحكم الكامل.',
      );

  @override
  Future<void> setDeviceBlocked(String mac, bool blocked) async =>
      _unsupported('حظر MAC');

  @override
  Future<void> setDeviceSpeedLimit(String mac, int limitMbps) async =>
      _unsupported('تحديد سرعة كل جهاز');

  @override
  Future<LineStats> fetchLineStats() async => _unsupported('فحص الخط');

  @override
  Future<void> updateWifi(WifiSettings settings) async =>
      _unsupported('تعديل الواي فاي');

  @override
  Future<void> updateDns(String primary, String secondary) async =>
      _unsupported('تعديل DNS');

  @override
  Future<void> reboot() async => _unsupported('إعادة التشغيل');
}

RouterDriverMeta _profile(
  String id,
  String vendor,
  String name,
  List<String> models, {
  String host = '192.168.1.1',
  bool dsl = false,
}) {
  return RouterDriverMeta(
    id: id,
    vendor: vendor,
    name: name,
    models: models,
    quotaSummary:
        'استهلاك كلي + كشف الأجهزة + إعدادات الشبكة (حصة دقيقة لكل جهاز تحتاج OpenWrt/MikroTik)',
    isExactQuota: false,
    defaultHost: host,
    capabilities: RouterCapabilities(
      perDeviceQuota: false,
      perDeviceSpeedLimit: false,
      macFiltering: true,
      guestWifi: true,
      dnsConfig: true,
      dslDiagnostics: dsl,
      backupRestore: true,
      reboot: true,
      wifiSettings: true,
    ),
  );
}

/// Every router family commonly issued or sold in Egypt.
final List<RouterDriverMeta> egyptRouterProfiles = [
  // --- Egyptian ISPs ---
  _profile('we', 'WE (المصرية للاتصالات)', 'WE Home Gateway', [
    'DG8045', 'DN8245V', 'DN8245X6', 'HG630V2', 'HG633', 'HG531V1',
    'ZXHN H168N', 'ZXHN H188A', 'Nokia G-1425G', 'FiberHome HG6145',
  ], dsl: true),
  _profile('vodafone', 'Vodafone Egypt', 'Vodafone Home Gateway', [
    'Huawei HG630V2', 'Huawei HG633', 'ZTE H168N', 'Technicolor TG588v',
    'Arcadyan VRV9517', 'Sercomm H500-s',
  ], dsl: true),
  _profile('orange', 'Orange Egypt', 'Orange Livebox / Home Gateway', [
    'Livebox', 'Huawei HG630V2', 'ZTE H168N', 'Sagemcom F@st 5655',
    'Arcadyan Livebox Fiber',
  ], dsl: true),
  _profile('etisalat', 'e& Egypt (اتصالات)', 'e& Home Gateway', [
    'Huawei HG630V2', 'ZTE H168N', 'Nokia G-140W', 'FiberHome HG6145F',
    'Technicolor DGA4132',
  ], dsl: true),
  // --- Fiber ONT ---
  _profile('nokia', 'Nokia', 'Nokia Fiber ONT / Beacon', [
    'G-010G', 'G-140W', 'G-1425G', 'G-2425G', 'Beacon 1.1', 'Beacon 2',
  ]),
  _profile('fiberhome', 'FiberHome', 'FiberHome ONT', [
    'HG6145', 'HG6145F', 'HG6245', 'AN5506',
  ]),
  _profile('alcatel', 'Alcatel-Lucent', 'Alcatel-Lucent ONT', [
    'I-010G', 'G-010G', '7368 ISAM',
  ]),
  // --- Retail brands in Egypt ---
  _profile('tplink', 'TP-Link', 'TP-Link Router / Archer / Deco', [
    'Archer C6', 'Archer C20', 'Archer AX10', 'Archer AX23', 'TL-WR841N',
    'TL-WR940N', 'Deco M4', 'Deco X20', 'Archer VR300', 'TD-W8961N',
  ], host: '192.168.0.1', dsl: true),
  _profile('dlink', 'D-Link', 'D-Link Router', [
    'DIR-615', 'DIR-825', 'DIR-842', 'DSL-2750U', 'DSL-224', 'COVR',
  ], host: '192.168.0.1', dsl: true),
  _profile('tenda', 'Tenda', 'Tenda Router / Nova', [
    'F3', 'F6', 'AC6', 'AC10', 'AC23', 'Nova MW3', 'Nova MW6', 'TX3',
  ], host: '192.168.0.1'),
  _profile('mercusys', 'Mercusys', 'Mercusys Router', [
    'MW305R', 'MW325R', 'AC10', 'AC12G', 'Halo S3',
  ], host: '192.168.1.1'),
  _profile('technicolor', 'Technicolor', 'Technicolor Gateway', [
    'TG588v', 'TG789vac', 'DGA4132', 'CGA2121',
  ], dsl: true),
  _profile('sagemcom', 'Sagemcom', 'Sagemcom Gateway', [
    'F@st 5655', 'F@st 3890', 'F@st 5366',
  ], dsl: true),
  _profile('arcadyan', 'Arcadyan', 'Arcadyan Gateway', [
    'VRV9517', 'Livebox Fiber', 'PRV3399',
  ], dsl: true),
  _profile('xiaomi', 'Xiaomi / Redmi', 'Xiaomi Mi Router', [
    'Mi Router 4A', 'Mi Router 4C', 'Redmi AX5', 'Redmi AX6', 'AX3000',
  ], host: '192.168.31.1'),
  _profile('asus', 'ASUS', 'ASUS Router', [
    'RT-AC1200', 'RT-AC59U', 'RT-AX53U', 'RT-AX58U', 'DSL-AC51',
  ], host: '192.168.1.1', dsl: true),
  _profile('netgear', 'NETGEAR', 'NETGEAR Router / Orbi', [
    'R6120', 'R6400', 'RAX10', 'Orbi RBK50',
  ], host: '192.168.1.1'),
  _profile('linksys', 'Linksys', 'Linksys Router / Velop', [
    'E1200', 'EA7500', 'MR7350', 'Velop',
  ], host: '192.168.1.1'),
  _profile('zyxel', 'Zyxel', 'Zyxel Router', [
    'VMG1312', 'VMG3925', 'NBG6604', 'DX3301',
  ], dsl: true),
  _profile('ruijie', 'Ruijie / Reyee', 'Ruijie Reyee Router', [
    'RG-EW1200', 'RG-EW1800GX', 'RG-M18', 'RG-EG105G',
  ]),
  _profile('ubiquiti', 'Ubiquiti', 'Ubiquiti UniFi / EdgeRouter', [
    'UniFi Dream Machine', 'EdgeRouter X', 'airCube', 'AmpliFi',
  ], host: '192.168.1.1'),
  _profile('grandstream', 'Grandstream', 'Grandstream Router', [
    'GWN7052', 'GWN7062', 'HT814',
  ]),
  _profile('comtrend', 'Comtrend', 'Comtrend Gateway', [
    'VR-3033', 'AR-5319', 'CT-5367',
  ], dsl: true),
  _profile('totolink', 'TOTOLINK', 'TOTOLINK Router', [
    'N200RE', 'A720R', 'X5000R',
  ], host: '192.168.0.1'),
  _profile('netis', 'Netis', 'Netis Router', [
    'WF2419', 'WF2780', 'DL4323',
  ], host: '192.168.1.1'),
  _profile('wavlink', 'Wavlink', 'Wavlink Router / Repeater', [
    'WL-WN531A6', 'WL-WN579X3', 'Aerial HD9',
  ], host: '192.168.10.1'),
  _profile('cudy', 'Cudy', 'Cudy Router', [
    'WR1300', 'WR2100', 'LT500',
  ], host: '192.168.10.1'),
  _profile('glinet', 'GL.iNet', 'GL.iNet Router', [
    'GL-MT300N', 'GL-AR750S', 'GL-AX1800',
  ], host: '192.168.8.1'),
  _profile('generic', 'أي راوتر آخر', 'راوتر عام (كشف تلقائي)', [
    'أي راوتر بلوحة تحكم ويب',
  ]),
];
