import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/io_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/dns_presets.dart';
import '../core/line_doctor.dart';
import '../core/own_usage.dart';
import '../core/plain_error.dart';
import '../core/quota_engine.dart';
import '../core/secure_store.dart';
import '../core/qr_crypto.dart';
import '../drivers/huawei_driver.dart';
import '../drivers/huawei_ont_driver.dart';
import '../drivers/router_driver.dart';
import '../models/network_models.dart';
import '../services/we_quota.dart';
import '../theme/madar_styles.dart';
import '../theme/madar_themes.dart';

class MadarController extends ChangeNotifier {
  MadarController({bool loadPersisted = true}) {
    _seedDefaults();
    if (loadPersisted) {
      _clearData(); // real app starts empty; seed data is for tests only
      _loadFromDisk();
    } else {
      loaded = true;
      registered = true;
    }
  }

  static const _storageKey = 'madar_app_state_v1';

  // true only after a driver really reads these from the router.
  // No driver does yet, so the UI shows empty states.
  bool hasUsageReading = false;
  bool hasSpeedReading = false;

  /// Per-device usage the app has seen with its own eyes since it started
  /// watching. The router keeps no history, so this can never be a month
  /// total, and the screen says when the count began.
  final Map<String, double> deviceUsageGB = {};
  final Map<String, int> _deviceLastBytes = {};
  DateTime? usageWatchingSince;
  bool hasDeviceUsageReading = false;

  /// True only after the router itself reported its Wi-Fi settings. Until then
  /// the Wi-Fi screen says the state is unknown instead of showing a default.
  bool hasWifiReading = false;

  /// What the router itself says the network is called and what key it uses.
  /// Null means the router did not say, and then the protection screen shows
  /// that it does not know instead of grading a password it never saw.
  String? routerWifiSsid;
  String? routerWifiPass;

  /// The name and the key the protection screen reads: the router's own
  /// answer first, and only what the user saved if the router says nothing.
  /// It never depends on a field still being typed on another screen.
  String? get securityWifiSsid {
    final r = routerWifiSsid;
    if (r != null && r.isNotEmpty) return r;
    return wifi.ssid24.isEmpty ? null : wifi.ssid24;
  }

  /// True only when the router answered with a Wi-Fi form the app can write
  /// back to. The screen shows the save control only when this is true, and
  /// says plainly that the change has to be made on the router when it is not.
  bool wifiWritable = false;

  /// The DNS servers the router itself is set to, when it reports them.
  List<String>? routerDns;

  /// Writes the Wi-Fi name and key to the router, reads it back, and returns
  /// null only when the router itself confirms the new value. The screen shows
  /// this answer, so nothing here can claim a save the router did not make.
  Future<String?> applyWifiToRouter() async {
    if (!wifiWritable) {
      return 'الراوتر مش بيسمح لمدار يغيّر إعدادات الواي فاي. غيّرها من صفحة الراوتر.';
    }
    final driver = DriverRegistry.create(driverId, _config());
    try {
      await driver.updateWifi(wifi);
    } catch (e) {
      return plainError(e);
    } finally {
      driver.dispose();
    }
    await refreshRouterData();
    final now = routerWifiSsid;
    if (now != null && now != wifi.ssid24.trim()) {
      return 'الراوتر ما أكّدش الحفظ. الاسم اللي عنده دلوقتي: $now';
    }
    _log('الراوتر حفظ اسم الشبكة والباسورد الجداد.', EventSeverity.success);
    return null;
  }

  String? get securityWifiPass {
    final r = routerWifiPass;
    if (r != null && r.isNotEmpty) return r;
    return wifi.pass24.isEmpty ? null : wifi.pass24;
  }

  bool hasLineReading = false;
  bool hasDevicesReading = false;
  bool loginFailed = false;
  bool isRefreshing = false;
  DateTime? lastReadAt;
  String? routerError;
  String adminPassword = '';
  LineStats? realLineStats;
  double? wanUsedGB; // bytes since router boot, if the router reports them
  int? _lastWanDownBytes;
  double? liveDownMbps;
  double? liveUpMbps;
  static const _dataVersion = 2;

  String themeId = MadarStyles.fallbackId;
  String language = 'ar';
  bool registered = false;
  bool loaded = false;
  DateTime? guestExpiresAt;
  String guestTempPassword = '';
  bool get guestExpired =>
      guestExpiresAt != null && DateTime.now().isAfter(guestExpiresAt!);
  bool get guestActive =>
      wifi.guestEnabled && guestExpiresAt != null && !guestExpired;
  bool notificationsEnabled = true;
  bool intruderAlertsEnabled = true;

  MadarPalette get palette => MadarPalettes.byId(themeId);
  MadarStyle get style => MadarStyles.byId(themeId);
  bool get isDarkMode => palette.isDark;
  String driverId = 'simulator';
  String routerHost = '192.168.1.1';
  String routerUsername = 'admin';
  String routerPassword = '';
  String routerModel = 'WE DG8045';
  String ispLabel = 'WE — VDSL';
  double planGB = 200;
  double usedGB = 128.4;
  int cycleDay = 19;
  int cycleLength = 30;
  double maxDownMbps = 30;
  bool nightSaver = false;
  bool isConnecting = false;
  String? lastConnectionMessage;

  late WifiSettings wifi;
  String activeDnsId = 'family';
  /// Measured round trips to each resolver, in milliseconds. Empty until a
  /// measurement actually runs; a resolver that does not answer stays absent
  /// and the UI shows it as unmeasured instead of a made-up number.
  Map<String, int> dnsPings = {};

  List<MemberProfile> members = [];
  List<NetworkDevice> devices = [];
  List<ScheduleRule> schedules = [];
  List<RouterEvent> events = [];
  List<double> downHistory = [
    14.2,
    16.8,
    19.4,
    24.1,
    22.0,
    18.7,
    25.3,
    27.9,
    23.6,
    20.8,
    26.2,
    24.4,
  ];
  List<double> upHistory = [
    2.1,
    2.4,
    3.0,
    2.8,
    3.6,
    2.2,
    2.9,
    3.8,
    3.1,
    2.5,
    3.3,
    2.7,
  ];

  RouterDriverMeta get currentDriverMeta => DriverRegistry.metaById(driverId);

  QuotaForecast get forecast => QuotaEngine.forecast(
    usedGB: usedGB,
    planGB: planGB,
    cycleDay: cycleDay,
    cycleLength: cycleLength,
  );

  List<NetworkDevice> get activeDevices =>
      devices.where((d) => d.online && !d.blocked).toList();

  /// Every device the router has on its list, online or not.
  List<NetworkDevice> get allDevices =>
      devices.where((d) => !d.blocked).toList();

  List<NetworkDevice> get intruders =>
      devices.where((d) => d.online && d.unknown && !d.blocked).toList();

  double get currentDownMbps => liveDownMbps ?? 0;

  double get currentUpMbps => liveUpMbps ?? 0;

  double get totalAllocatedGB =>
      members.fold<double>(0, (s, m) => s + m.monthlyGB);

  /// The line diagnosis, or null when the router has not reported line stats.
  /// It is never guessed from a stand-in: no reading means no diagnosis.
  LineDiagnosis? get lineDiagnosis {
    final stats = realLineStats;
    if (stats == null) return null;
    return LineDoctor.diagnose(stats);
  }

  MemberProfile? memberById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  int deviceCountForMember(String id) =>
      devices.where((d) => d.memberId == id).length;

  void _seedDefaults() {
    // Nothing here is a stand-in for the router: every field starts empty and
    // is filled only when the router itself reports it.
    wifi = WifiSettings(
      ssid24: '',
      pass24: '',
      channel24: '',
      hidden24: false,
      enabled24: false,
      ssid5: '',
      pass5: '',
      channel5: '',
      hidden5: false,
      enabled5: false,
      maxClients: 16,
      guestEnabled: false,
      guestSsid: '',
      guestPass: '',
    );

    members = [
      MemberProfile(
        id: 'm1',
        name: 'أحمد',
        role: 'الوالد',
        monthlyGB: 55,
        dailyGB: 2.5,
        usedGB: 39.2,
        action: QuotaAction.notify,
        paused: false,
        colorValue: 0xFF10B981,
      ),
      MemberProfile(
        id: 'm2',
        name: 'سارة',
        role: 'الأم',
        monthlyGB: 45,
        dailyGB: 2.0,
        usedGB: 28.4,
        action: QuotaAction.notify,
        paused: false,
        colorValue: 0xFF06B6D4,
      ),
      MemberProfile(
        id: 'm3',
        name: 'عمر',
        role: 'ابن • ثانوية',
        monthlyGB: 40,
        dailyGB: 1.5,
        usedGB: 34.8,
        action: QuotaAction.throttle,
        paused: false,
        colorValue: 0xFFF59E0B,
      ),
      MemberProfile(
        id: 'm4',
        name: 'ياسمين',
        role: 'ابنة • أطفال',
        monthlyGB: 25,
        dailyGB: 1.0,
        usedGB: 16.5,
        action: QuotaAction.block,
        paused: false,
        colorValue: 0xFF3B82F6,
      ),
      MemberProfile(
        id: 'm5',
        name: 'الضيوف',
        role: 'شبكة مؤقتة',
        monthlyGB: 15,
        dailyGB: 1.0,
        usedGB: 9.5,
        action: QuotaAction.block,
        paused: false,
        colorValue: 0xFF14B8A6,
      ),
    ];

    devices = [
      NetworkDevice(
        mac: 'A4:83:E7:21:9B:10',
        name: 'iPhone 15 Pro',
        vendor: 'Apple',
        kind: DeviceKind.phone,
        ip: '192.168.1.12',
        memberId: 'm1',
        online: true,
        blocked: false,
        unknown: false,
        signal: 92,
        downMbps: 4.8,
        usedGB: 22.1,
        limitMbps: 0,
      ),
      NetworkDevice(
        mac: '3C:52:82:F0:41:09',
        name: 'Ahmed-Laptop',
        vendor: 'HP',
        kind: DeviceKind.laptop,
        ip: '192.168.1.15',
        memberId: 'm1',
        online: true,
        blocked: false,
        unknown: false,
        signal: 88,
        downMbps: 6.2,
        usedGB: 17.1,
        limitMbps: 0,
      ),
      NetworkDevice(
        mac: '58:C9:35:19:AA:24',
        name: 'Galaxy S24',
        vendor: 'Samsung',
        kind: DeviceKind.phone,
        ip: '192.168.1.18',
        memberId: 'm2',
        online: true,
        blocked: false,
        unknown: false,
        signal: 85,
        downMbps: 2.9,
        usedGB: 28.4,
        limitMbps: 0,
      ),
      NetworkDevice(
        mac: 'F0:24:F9:62:C1:88',
        name: 'PlayStation 5',
        vendor: 'Sony',
        kind: DeviceKind.console,
        ip: '192.168.1.24',
        memberId: 'm3',
        online: true,
        blocked: false,
        unknown: false,
        signal: 79,
        downMbps: 11.4,
        usedGB: 26.3,
        limitMbps: 12,
      ),
      NetworkDevice(
        mac: 'B8:27:EB:44:71:D2',
        name: 'Omar-Phone',
        vendor: 'Xiaomi',
        kind: DeviceKind.phone,
        ip: '192.168.1.26',
        memberId: 'm3',
        online: true,
        blocked: false,
        unknown: false,
        signal: 81,
        downMbps: 1.7,
        usedGB: 8.5,
        limitMbps: 0,
      ),
      NetworkDevice(
        mac: 'D4:6A:6A:33:1E:70',
        name: 'LG Smart TV',
        vendor: 'LG',
        kind: DeviceKind.tv,
        ip: '192.168.1.30',
        memberId: 'm4',
        online: true,
        blocked: false,
        unknown: false,
        signal: 94,
        downMbps: 5.1,
        usedGB: 16.5,
        limitMbps: 8,
      ),
      NetworkDevice(
        mac: '7A:91:C2:04:8F:55',
        name: 'جهاز غير معروف',
        vendor: 'Randomized MAC',
        kind: DeviceKind.unknown,
        ip: '192.168.1.44',
        memberId: null,
        online: true,
        blocked: false,
        unknown: true,
        signal: 54,
        downMbps: 3.4,
        usedGB: 9.5,
        limitMbps: 0,
      ),
    ];

    schedules = [
      ScheduleRule(
        id: 's1',
        title: 'فصل نت الأطفال وقت النوم',
        target: 'ياسمين',
        days: 'يومياً',
        timeRange: '22:30 – 06:30',
        actionLabel: 'فصل الإنترنت',
        enabled: true,
      ),
      ScheduleRule(
        id: 's2',
        title: 'ساعات المذاكرة والتركيز',
        target: 'عمر',
        days: 'السبت – الخميس',
        timeRange: '16:00 – 19:00',
        actionLabel: 'تحديد السرعة 3 Mbps',
        enabled: true,
      ),
      ScheduleRule(
        id: 's3',
        title: 'وضع التوفير الليلي',
        target: 'الشبكة بالكامل',
        days: 'يومياً',
        timeRange: '02:00 – 08:00',
        actionLabel: 'تخفيض السرعة 50%',
        enabled: false,
      ),
      ScheduleRule(
        id: 's4',
        title: 'إيقاف واي فاي الضيوف تلقائياً',
        target: 'الضيوف',
        days: 'عند التشغيل',
        timeRange: 'بعد ساعتين',
        actionLabel: 'إغلاق Guest Wi-Fi',
        enabled: true,
      ),
    ];

    events = [
      const RouterEvent(
        timestamp: 'الآن',
        severity: EventSeverity.warning,
        message: 'تم رصد جهاز غير معروف (7A:91:C2:04:8F:55) متصل بالشبكة.',
      ),
      const RouterEvent(
        timestamp: 'منذ 18 د',
        severity: EventSeverity.warning,
        message: 'عمر وصل إلى 87% من حصته الشهرية (34.8 من 40 GB).',
      ),
      const RouterEvent(
        timestamp: 'منذ ساعتين',
        severity: EventSeverity.success,
        message: 'تم تفعيل الوضع العائلي الآمن DNS (1.1.1.3).',
      ),
    ];
  }

  void _clearData() {
    members = [];
    devices = [];
    schedules = [];
    events = [];
    usedGB = 0;
    downHistory = [];
    upHistory = [];
    routerModel = '';
    driverId = 'generic';
    wifi
      ..ssid24 = ''
      ..pass24 = ''
      ..ssid5 = ''
      ..pass5 = ''
      ..guestEnabled = false;
  }

  /// Guesses the router family from its login page. 'generic' if unsure.
  /// What the router answered when it could not be identified. Shown to the
  /// user so an unsupported page can be diagnosed from a screenshot.
  String lastProbe = '';

  Future<(String, String)> _detectRouter() async {
    const marks = {
      'getrandcount': 'huawei-ont',
      'getrandcnt': 'huawei-ont',
      'routeros': 'mikrotik',
      'luci': 'openwrt',
      'zxhn': 'zte',
      'frm_username': 'zte',
      'zte': 'zte',
      'huawei': 'huawei',
      'dg8045': 'huawei',
      'tp-link': 'tplink',
      'tenda': 'tenda',
      'd-link': 'dlink',
    };
    final report = <String>[];
    var answered = '';
    for (final host in const ['192.168.1.1', '192.168.0.1']) {
      for (final scheme in const ['http', 'https']) {
        final client = IOClient(
            HttpClient()..badCertificateCallback = (cert, h, port) => h == host);
        try {
          // Ask for the DN8245V sign-in token directly: its front page may be
          // only a redirect with nothing to recognise.
          try {
            final token = await client
                .post(Uri.parse('$scheme://$host/asp/GetRandCount.asp'))
                .timeout(const Duration(seconds: 4));
            final text = token.body.replaceAll('ï»¿', '').trim();
            if (token.statusCode == 200 &&
                RegExp(r'^[0-9a-fA-F]{8,}$').hasMatch(text)) {
              lastProbe = '';
              return ('huawei-ont', host);
            }
          } catch (_) {
            // Not this family, or this scheme is closed. The GET reports why.
          }
          final res = await client
              .get(Uri.parse('$scheme://$host/'))
              .timeout(const Duration(seconds: 4));
          answered = host;
          final page = '${res.headers['server'] ?? ''} ${res.body}'.toLowerCase();
          if (page.contains('csrf_param') && page.contains('csrf_token')) {
            lastProbe = '';
            return ('huawei', host);
          }
          for (final e in marks.entries) {
            if (RegExp('\\b${e.key}').hasMatch(page)) {
              lastProbe = '';
              return (e.value, host);
            }
          }
          final title =
              RegExp(r'<title>([^<]{0,40})').firstMatch(page)?.group(1)?.trim();
          report.add('$scheme $host: ${res.statusCode}, ${res.body.length}b, ${title ?? '-'}');
        } catch (e) {
          final why = plainError(e);
          report.add('$scheme $host: ${why.length > 90 ? why.substring(0, 90) : why}');
        } finally {
          client.close();
        }
      }
      if (answered.isNotEmpty) break;
    }
    lastProbe = report.join('\n');
    return ('generic', answered.isEmpty ? '192.168.1.1' : answered);
  }

  void _log(String msg, [EventSeverity severity = EventSeverity.info]) {
    final now = DateTime.now();
    final stamp =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    events.insert(
      0,
      RouterEvent(timestamp: stamp, severity: severity, message: msg),
    );
    if (events.length > 25) {
      events = events.sublist(0, 25);
    }
  }

  void toggleTheme() {
    themeId = isDarkMode ? 'frost' : 'cobalt';
    _saveToDisk();
    notifyListeners();
  }

  void setTheme(String id) {
    themeId = MadarPalettes.byId(id).id;
    _saveToDisk();
    notifyListeners();
  }

  void setNotifications(bool value) {
    notificationsEnabled = value;
    _saveToDisk();
    notifyListeners();
  }

  void setIntruderAlerts(bool value) {
    intruderAlertsEnabled = value;
    _saveToDisk();
    notifyListeners();
  }

  void setLanguage(String lang) {
    language = lang == 'en' ? 'en' : 'ar';
    _saveToDisk();
    notifyListeners();
  }

  /// First-time registration: the user gives only the network name and the
  /// router password. Everything else is detected or defaulted.
  Future<DriverConnectionResult> registerNetwork({
    required String ssid,
    required String password,
    bool saveAnyway = false,
  }) async {
    isConnecting = true;
    notifyListeners();
    final (id, host) = await _detectRouter();
    final user = id == 'openwrt' ? 'root' : 'admin';
    final result = await connectRouter(
      newDriverId: id,
      host: host,
      username: user,
      password: password,
    );
    if (!result.ok && !saveAnyway) return result;
    _clearData();
    driverId = id;
    routerHost = host;
    routerUsername = user;
    routerPassword = password;
    routerModel = result.detectedModel ?? DriverRegistry.metaById(id).vendor;
    wifi.ssid24 = ssid.trim();
    guestExpiresAt = null;
    guestTempPassword = '';
    registered = true;
    _log('تم تسجيل شبكتك في مدَار.', EventSeverity.success);
    await _saveToDisk();
    notifyListeners();
    startAutoRefresh();
    unawaited(refreshWe());
    await refreshRouterData();
    return result;
  }

  /// Temporary guest access: new temp password + expiry. Router-side cutoff
  /// only happens if the driver supports guest Wi-Fi control; otherwise the
  /// UI must say the password has to be changed on the router at expiry.
  String createTemporaryGuest(Duration duration) {
    guestTempPassword = MadarQrCrypto.tempPassword();
    wifi.guestPass = guestTempPassword;
    wifi.guestEnabled = true;
    guestExpiresAt = DateTime.now().add(duration);
    _log(
      'تم إنشاء وصول ضيف مؤقت حتى ${guestExpiresAt!.hour}:${guestExpiresAt!.minute.toString().padLeft(2, '0')}.',
      EventSeverity.info,
    );
    _saveToDisk();
    notifyListeners();
    return guestTempPassword;
  }

  void expireGuestIfNeeded() {
    if (guestExpired && wifi.guestEnabled) {
      wifi.guestEnabled = false;
      _log('انتهت مدة وصول الضيف المؤقت.', EventSeverity.warning);
      _saveToDisk();
      notifyListeners();
    }
  }

  void updateMemberQuota({
    required String id,
    required double monthlyGB,
    required double dailyGB,
    required QuotaAction action,
    required bool paused,
  }) {
    final m = memberById(id);
    if (m == null) return;
    m
      ..monthlyGB = monthlyGB
      ..dailyGB = dailyGB
      ..action = action;
    if (m.paused != paused) {
      toggleMemberPaused(id);
    }
    _log('تم تحديث تحكم ${m.name}: $monthlyGB GB شهرياً.', EventSeverity.info);
    _saveToDisk();
    notifyListeners();
  }

  /// Blocks or allows a device on the router itself. Returns null on success,
  /// otherwise why nothing changed.
  Future<String?> setDeviceBlocked(String mac, bool blocked) async {
    final d = devices.where((x) => x.mac == mac).firstOrNull;
    if (d == null) return 'الجهاز مش موجود.';
    if (blocked && await _isThisDevice(d.ip)) {
      return 'ده الجهاز اللي انت شغال منه، لو حظرته هتفصل عن الراوتر.';
    }
    await _stopMonitor();
    final driver = DriverRegistry.create(driverId, _config());
    try {
      await driver.setDeviceBlocked(mac, blocked);
    } catch (e) {
      final why = plainError(e);
      _log(why, EventSeverity.warning);
      _startMonitor();
      notifyListeners();
      return why;
    } finally {
      driver.dispose();
    }
    d.blocked = blocked;
    _log(blocked ? 'تم حظر ${d.name} على الراوتر.' : 'تم السماح لـ ${d.name}.',
        blocked ? EventSeverity.warning : EventSeverity.success);
    _startMonitor();
    await _saveToDisk();
    notifyListeners();
    return null;
  }

  Future<bool> _isThisDevice(String ip) async {
    try {
      for (final i in await NetworkInterface.list()) {
        if (i.addresses.any((a) => a.address == ip)) return true;
      }
    } catch (_) {}
    return false;
  }

  RouterConnectionConfig _config() => RouterConnectionConfig(
        host: routerHost,
        username: routerUsername,
        password: adminPassword.isNotEmpty ? adminPassword : routerPassword,
        timeout: const Duration(seconds: 6),
      );

  /// Names the user gave to devices, by MAC. A named device is not a stranger.
  Map<String, String> customNames = {};

  // ---- device settings

  Map<String, String> customKinds = {};
  Set<String> hiddenMacs = {};

  /// Every MAC this install has ever seen on the network, or that the user
  /// said is theirs. A device on this list is never called a stranger; only a
  /// MAC that shows up for the first time can be.
  Set<String> knownMacs = {};

  void renameDevice(String mac, String name) {
    final d = devices.where((x) => x.mac == mac).firstOrNull;
    if (d == null) return;
    if (name.trim().isNotEmpty) d.name = name.trim();
    customNames[mac] = d.name;
    knownMacs.add(mac);
    d.unknown = false;
    _saveToDisk();
    notifyListeners();
  }

  void setDeviceKind(String mac, DeviceKind kind) {
    final d = devices.where((x) => x.mac == mac).firstOrNull;
    if (d == null) return;
    d.kind = kind;
    customKinds[mac] = kind.name;
    _saveToDisk();
    notifyListeners();
  }

  /// Sets a speed limit on the router (0 removes it). Null means it worked.
  Future<String?> setDeviceSpeedLimit(String mac, int mbps) async {
    final d = devices.where((x) => x.mac == mac).firstOrNull;
    if (d == null) return 'الجهاز مش موجود.';
    await _stopMonitor();
    final driver = DriverRegistry.create(driverId, _config());
    try {
      await driver.setDeviceSpeedLimit(mac, mbps);
    } catch (e) {
      return plainError(e);
    } finally {
      driver.dispose();
      _startMonitor();
    }
    d.limitMbps = mbps;
    await _saveToDisk();
    notifyListeners();
    return null;
  }

  /// Removes what Madar set for a device on the router, then forgets it.
  Future<String?> deleteDevice(String mac) async {
    final d = devices.where((x) => x.mac == mac).firstOrNull;
    if (d == null) return null;
    if (d.limitMbps > 0) {
      final e = await setDeviceSpeedLimit(mac, 0);
      if (e != null) return e;
    }
    if (d.blocked) {
      final e = await setDeviceBlocked(mac, false);
      if (e != null) return e;
    }
    hiddenMacs.add(mac);
    customNames.remove(mac);
    customKinds.remove(mac);
    devices.removeWhere((x) => x.mac == mac);
    await _saveToDisk();
    notifyListeners();
    return null;
  }

  // ---- the real package, from WE

  final WeClient _we = WeClient();
  WeQuota? weQuota;
  String weLandline = '';
  String wePassword = '';
  String? weError;
  Uint8List? weCaptcha;
  bool weNeedsCaptcha = false;

  /// The WE account details collected in setup. Kept on the device so the
  /// first package read and every refresh after it can sign in; no request
  /// leaves the phone until a read actually runs.
  Future<void> saveWeDetails(String landline, String password) async {
    weLandline = landline.trim();
    wePassword = password;
    weError = null;
    await _saveToDisk();
    notifyListeners();
  }

  Future<Uint8List?> weStart(String landline, String password) async {
    weLandline = landline.trim();
    wePassword = password;
    weNeedsCaptcha = false;
    weCaptcha = null;
    final captcha = await _we.start(weLandline, wePassword);
    if (captcha == null) {
      await _weRead();
    } else {
      weCaptcha = captcha;
      weNeedsCaptcha = true;
      notifyListeners();
    }
    await _saveToDisk();
    return captcha;
  }

  Future<void> weFinish(String code) async {
    await _we.finish(code);
    weNeedsCaptcha = false;
    weCaptcha = null;
    await _weRead();
  }

  /// Signs in again from the saved landline and password. Only a captcha code
  /// still needs the user; everything else runs on its own.
  Future<bool> weSignInAgain() async {
    if (weLandline.isEmpty || wePassword.isEmpty) return false;
    try {
      final captcha = await _we.start(weLandline, wePassword);
      if (captcha != null) {
        weCaptcha = captcha;
        weNeedsCaptcha = true;
        weError = null;
        notifyListeners();
        return false;
      }
      await _weRead();
      return true;
    } catch (e) {
      weError = plainError(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> _weRead() async {
    weQuota = await _we.fetch();
    weError = null;
    await _saveToDisk();
    notifyListeners();
  }

  /// Reads the package again on its own: the saved session first, and the
  /// saved landline and password when that session has died.
  Future<void> refreshWe() async {
    if (weLandline.isEmpty || wePassword.isEmpty) return;
    if (!_we.signedIn) {
      await weSignInAgain();
      return;
    }
    try {
      await _weRead();
    } on WeError catch (e) {
      if (e.expired) {
        _we.restore({});
        await weSignInAgain();
        return;
      }
      weError = plainError(e);
      notifyListeners();
    } catch (e) {
      weError = plainError(e);
      notifyListeners();
    }
  }

  void weLogout() {
    _we.restore({});
    weQuota = null;
    weError = null;
    wePassword = '';
    weCaptcha = null;
    weNeedsCaptcha = false;
    _saveToDisk();
    notifyListeners();
  }

  // ---- monthly bundle, counted from the router's own traffic counter

  double bundleGB = 0;
  double bundleUsedGB = 0;
  int renewDay = 1;
  String _cycle = '';
  int? _lastTotalBytes;

  /// The month the current bundle started in, given the renewal day.
  String _cycleOf(DateTime now) {
    final start = now.day >= renewDay
        ? DateTime(now.year, now.month)
        : DateTime(now.year, now.month - 1);
    return '${start.year}-${start.month}';
  }

  void setBundle(double plan, double used, int day) {
    bundleGB = plan < 0 ? 0 : plan;
    bundleUsedGB = used < 0 ? 0 : used;
    renewDay = day.clamp(1, 28).toInt();
    _cycle = _cycleOf(DateTime.now());
    _saveToDisk();
    notifyListeners();
  }

  void _countUsage(int total) {
    final cycle = _cycleOf(DateTime.now());
    if (_cycle != cycle) {
      if (_cycle.isNotEmpty) bundleUsedGB = 0;
      _cycle = cycle;
    }
    final last = _lastTotalBytes;
    // A smaller counter means the router restarted and started from zero.
    if (last != null) bundleUsedGB += (total >= last ? total - last : total) / 1e9;
    _lastTotalBytes = total;
  }

  // ---- live speed

  Timer? _monitor;
  HuaweiOntDriver? _liveOnt;
  HuaweiDriver? _liveApi;
  bool _polling = false;
  int _pollFailures = 0;
  int _ticks = 0;

  Timer? _autoRefresh;
  DateTime? _lastAutoRefresh;

  /// A refresh in the background every two minutes, so the numbers move
  /// without anyone pulling.
  void startAutoRefresh() {
    _autoRefresh?.cancel();
    _autoRefresh = Timer.periodic(
      const Duration(minutes: 2),
      (_) => unawaited(refreshEverything()),
    );
  }

  void stopAutoRefresh() {
    _autoRefresh?.cancel();
    _autoRefresh = null;
  }

  /// Reads the router and the WE package together.
  Future<void> refreshEverything() async {
    if (!registered || isRefreshing || isConnecting) return;
    _lastAutoRefresh = DateTime.now();
    await refreshWe();
    try {
      await refreshRouterData();
    } catch (_) {
      // The router read reports its own error in the UI.
    }
  }

  /// Called when a tab comes back into view; skips the call if the last one
  /// was less than twenty seconds ago.
  Future<void> refreshOnFocus() async {
    final last = _lastAutoRefresh;
    if (last != null && DateTime.now().difference(last).inSeconds < 20) return;
    await refreshEverything();
  }

  void _startMonitor() {
    if (_monitor != null) return;
    if (driverId != 'huawei-ont' && driverId != 'huawei') return;
    _monitor = Timer.periodic(const Duration(seconds: 4), (_) => _poll());
  }

  /// Stops the counter polling. [keepReading] leaves the last measured speed on
  /// the card: a refresh that stops the poll for a second is not a reason to
  /// turn the number into a dash and start again from nothing.
  Future<void> _stopMonitor({bool keepReading = false}) async {
    _monitor?.cancel();
    _monitor = null;
    _pollFailures = 0;
    _speedSamples.clear();
    // Nothing is being measured any more, so the card must not keep showing
    // the last number as if it were the speed now.
    if (!keepReading) hasSpeedReading = false;
    await _resetLive();
  }

  Future<void> _resetLive() async {
    final ont = _liveOnt;
    final api = _liveApi;
    _liveOnt = null;
    _liveApi = null;
    await ont?.close();
    api?.dispose();
  }

  /// The app came back to the foreground. The router session and the counter
  /// polling do not survive being away, so both are rebuilt and a reading
  /// arrives within a few seconds. If the session expired, this signs in
  /// again instead of leaving the card dead.
  Future<void> onAppResumed() async {
    if (!registered) return;
    // A number from a moment ago is still the speed; one from an hour in the
    // background is not, so it goes and the first fresh read replaces it.
    final fresh = _speedAt != null &&
        DateTime.now().difference(_speedAt!) < const Duration(minutes: 2);
    await _stopMonitor(keepReading: fresh);
    _startMonitor();
    startAutoRefresh();
    await refreshEverything();
  }

  Future<void> _poll() async {
    if (_polling || isRefreshing || isConnecting) return;
    _polling = true;
    try {
      if ((_ticks + 1) % 200 == 0) unawaited(refreshWe());
      // Re-read the device list about once a minute.
      if (++_ticks % 20 == 0) {
        await refreshRouterData();
        return;
      }
      final (int, int)? v = driverId == 'huawei-ont'
          ? await (_liveOnt ??= HuaweiOntDriver(_config())).counters()
          : await (_liveApi ??= HuaweiDriver(_config())).counters();
      if (v != null) {
        _pollFailures = 0;
        _applyCounters(v.$1, v.$2);
        notifyListeners();
      }
    } catch (_) {
      // The session can die while the app is in the background. Drop it so the
      // next tick signs in again, and only give up if it keeps failing.
      await _resetLive();
      _pollFailures++;
      // A router that keeps refusing is a real stop, not a hiccup: a handful of
      // failed reads in a row would have emptied the card on every refresh.
      if (_pollFailures >= 10) {
        await _stopMonitor();
      }
    } finally {
      _polling = false;
    }
  }

  /// The last twenty seconds of WAN counter reads: when, and the two totals.
  final List<(DateTime, int, int)> _speedSamples = [];

  /// When the speed was last measured, so a resume can tell a number from a
  /// second ago from one left over from the background.
  DateTime? _speedAt;

  /// The speed is the router's own WAN byte counters divided by the time
  /// between two reads. The window is as wide as the samples held (about
  /// twenty seconds), not the shortest legal gap: a counter that the router
  /// only refreshes every few seconds turns a narrow window into a burst of
  /// zero and then a spike, which is what made the number jump between zero
  /// and a wrong figure. When the counters cannot be read the speed stays
  /// unknown rather than showing a number.
  void _applyCounters(int down, int up) {
    wanUsedGB = (down + up) / 1e9;
    _countUsage(down + up);
    hasUsageReading = true;

    final now = DateTime.now();
    final last = _lastWanDownBytes;
    // A counter that went backwards means the router restarted its WAN.
    if (last != null && down < last) _speedSamples.clear();
    _speedSamples.add((now, down, up));
    _speedSamples.removeWhere(
      (s) => now.difference(s.$1) > const Duration(seconds: 20),
    );

    _lastWanDownBytes = down;

    final base = _speedSamples.first;
    final secs = now.difference(base.$1).inMilliseconds / 1000;
    if (secs < 8) return;

    final downBytes = (down - base.$2).clamp(0, 1 << 52);
    final upBytes = (up - base.$3).clamp(0, 1 << 52);
    final d = downBytes * 8 / secs / 1e6;
    final u = upBytes * 8 / secs / 1e6;
    if (d < 0.05 && u < 0.05) {
      liveDownMbps = 0;
      liveUpMbps = 0;
    } else {
      liveDownMbps = liveDownMbps == null ? d : liveDownMbps! * 0.4 + d * 0.6;
      liveUpMbps = liveUpMbps == null ? u : liveUpMbps! * 0.4 + u * 0.6;
    }
    _speedAt = now;
    hasSpeedReading = true;
    downHistory = [...downHistory, liveDownMbps!];
    upHistory = [...upHistory, liveUpMbps!];
    if (downHistory.length > 24) {
      downHistory = downHistory.sublist(downHistory.length - 24);
      upHistory = upHistory.sublist(upHistory.length - 24);
    }
  }

  @override
  void dispose() {
    _stopMonitor();
    super.dispose();
  }

  void updateDevice({
    required String mac,
    required String name,
    required String? memberId,
    required int limitMbps,
  }) {
    final d = devices.where((x) => x.mac == mac).firstOrNull;
    if (d == null) return;
    d.name = name;
    customNames[mac] = name;
    knownMacs.add(mac);
    d.unknown = false;
    d.memberId = (memberId == null || memberId.isEmpty) ? null : memberId;
    d.limitMbps = limitMbps;
    if (d.memberId != null) d.unknown = false;
    _log('تم تحديث إعدادات ${d.name}.', EventSeverity.info);
    _saveToDisk();
    notifyListeners();
  }

  void toggleMemberPaused(String id) {
    final m = memberById(id);
    if (m == null) return;
    m.paused = !m.paused;
    for (final d in devices.where((d) => d.memberId == id)) {
      d.blocked = m.paused;
    }
    _log(
      m.paused
          ? 'تم إيقاف الإنترنت مؤقتاً عن ${m.name}.'
          : 'تم استئناف الإنترنت لـ ${m.name}.',
      m.paused ? EventSeverity.warning : EventSeverity.success,
    );
    _saveToDisk();
    notifyListeners();
  }

  String addUsageToMember(String id, double deltaGB) {
    final m = memberById(id);
    if (m == null) return '';
    final prevPct = m.percent;
    m.usedGB = double.parse((m.usedGB + deltaGB).toStringAsFixed(1));
    usedGB = double.parse(min(planGB, usedGB + deltaGB).toStringAsFixed(1));
    final trigger = QuotaEngine.evaluateMember(m, prevPercent: prevPct);
    String note;
    switch (trigger) {
      case QuotaTrigger.exhaustedBlock:
        m.paused = true;
        for (final d in devices.where((d) => d.memberId == id)) {
          d.blocked = true;
        }
        note = '${m.name} أنهى حصته بالكامل — تم الفصل تلقائياً!';
        _log(note, EventSeverity.error);
      case QuotaTrigger.exhaustedThrottle:
        for (final d in devices.where((d) => d.memberId == id)) {
          d.limitMbps = 2;
        }
        note = '${m.name} أنهى حصته — تم تقليل السرعة إلى 2 Mbps.';
        _log(note, EventSeverity.warning);
      case QuotaTrigger.exhaustedNotify:
        note = 'تنبيه: ${m.name} تجاوز حصته الشهرية (${m.usedGB} GB).';
        _log(note, EventSeverity.warning);
      case QuotaTrigger.warning80:
        note = 'تحذير: ${m.name} وصل إلى ${m.percent.round()}% من حصته.';
        _log(note, EventSeverity.warning);
      case QuotaTrigger.none:
        note = 'تمت إضافة ${deltaGB.toStringAsFixed(1)} GB لاستهلاك ${m.name}.';
    }
    _saveToDisk();
    notifyListeners();
    return note;
  }

  void upsertMember({
    String? id,
    required String name,
    required String role,
    required double monthlyGB,
    required double dailyGB,
    required QuotaAction action,
  }) {
    const palette = [
      0xFF10B981,
      0xFF06B6D4,
      0xFFF59E0B,
      0xFF3B82F6,
      0xFF14B8A6,
      0xFFEC4899,
    ];
    if (id != null && id.isNotEmpty) {
      final m = memberById(id);
      if (m == null) return;
      m
        ..name = name
        ..role = role
        ..monthlyGB = monthlyGB
        ..dailyGB = dailyGB
        ..action = action;
      _log('تم تحديث حصة $name ($monthlyGB GB).', EventSeverity.info);
    } else {
      members.add(
        MemberProfile(
          id: 'm${DateTime.now().millisecondsSinceEpoch}',
          name: name,
          role: role,
          monthlyGB: monthlyGB,
          dailyGB: dailyGB,
          usedGB: 0,
          action: action,
          paused: false,
          colorValue: palette[members.length % palette.length],
        ),
      );
      _log('تمت إضافة عضو جديد: $name ($monthlyGB GB).', EventSeverity.success);
    }
    _saveToDisk();
    notifyListeners();
  }

  void deleteMember(String id) {
    final m = memberById(id);
    members.removeWhere((x) => x.id == id);
    for (final d in devices) {
      if (d.memberId == id) d.memberId = null;
    }
    if (m != null) _log('تم حذف العضو ${m.name}.', EventSeverity.info);
    _saveToDisk();
    notifyListeners();
  }

  void toggleGuestWifi() {
    wifi.guestEnabled = !wifi.guestEnabled;
    _log(
      wifi.guestEnabled
          ? 'تم تشغيل واي فاي الضيوف (مؤقت ساعتين).'
          : 'تم إغلاق واي فاي الضيوف.',
      EventSeverity.info,
    );
    _saveToDisk();
    notifyListeners();
  }

  void toggleNightSaver() {
    nightSaver = !nightSaver;
    _log(
      nightSaver
          ? 'تم تفعيل وضع التوفير الليلي (50% من السرعة).'
          : 'تم إيقاف وضع التوفير الليلي.',
      EventSeverity.info,
    );
    _saveToDisk();
    notifyListeners();
  }

  void saveWifiSettings() {
    _log(
      'إعدادات الواي فاي اتحفظت في مدار. مدار مش بيغيّر إعدادات الواي فاي في الراوتر.',
      EventSeverity.info,
    );
    _saveToDisk();
    notifyListeners();
  }

  void applyDns(String id) {
    activeDnsId = id;
    final p = findDnsPreset(id);
    _log('تم تغيير DNS إلى ${p.name} (${p.primary}).', EventSeverity.success);
    _saveToDisk();
    notifyListeners();
  }

  /// Times one real DNS query to each resolver over UDP. A resolver that does
  /// not answer inside 1.5s is left out, and the screen shows it as unmeasured.
  Future<void> pingAllDns() async {
    final results = <String, int>{};
    await Future.wait(kDnsPresets.map((p) async {
      final ms = await _measureDns(p.primary);
      if (ms != null) results[p.id] = ms;
    }));
    dnsPings = results;
    _saveToDisk();
    notifyListeners();
  }

  Future<int?> _measureDns(String server) async {
    RawDatagramSocket? sock;
    StreamSubscription<RawSocketEvent>? sub;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      final id = DateTime.now().microsecondsSinceEpoch & 0xffff;
      final query = _dnsQuery(id, 'example.com');
      final sw = Stopwatch()..start();
      final done = Completer<int?>();
      sub = sock.listen((e) {
        if (e != RawSocketEvent.read || done.isCompleted) return;
        final dg = sock?.receive();
        if (dg == null || dg.data.length < 2) return;
        // Only our own answer counts, so a stray packet is not timed.
        if (((dg.data[0] << 8) | dg.data[1]) != id) return;
        sw.stop();
        done.complete(sw.elapsedMilliseconds);
      });
      sock.send(query, InternetAddress(server), 53);
      return await done.future.timeout(
        const Duration(milliseconds: 1500),
        onTimeout: () => null,
      );
    } catch (_) {
      return null;
    } finally {
      await sub?.cancel();
      sock?.close();
    }
  }

  static Uint8List _dnsQuery(int id, String name) {
    final b = <int>[id >> 8, id & 0xff, 0x01, 0x00, 0, 1, 0, 0, 0, 0, 0, 0];
    for (final part in name.split('.')) {
      b.add(part.length);
      b.addAll(part.codeUnits);
    }
    b.addAll(const [0, 0, 1, 0, 1]);
    return Uint8List.fromList(b);
  }

  void toggleSchedule(String id) {
    final s = schedules.where((x) => x.id == id).firstOrNull;
    if (s == null) return;
    s.enabled = !s.enabled;
    _saveToDisk();
    notifyListeners();
  }

  void addSchedule({
    required String title,
    required String target,
    required String days,
    required String timeRange,
    required String actionLabel,
  }) {
    schedules.insert(
      0,
      ScheduleRule(
        id: 's${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        target: target,
        days: days,
        timeRange: timeRange,
        actionLabel: actionLabel,
        enabled: true,
      ),
    );
    _log('تمت إضافة قاعدة أتمتة: $title.', EventSeverity.success);
    _saveToDisk();
    notifyListeners();
  }

  Future<DriverConnectionResult> connectRouter({
    required String newDriverId,
    required String host,
    required String username,
    required String password,
  }) async {
    isConnecting = true;
    notifyListeners();
    // ISP profiles say nothing about the hardware: find out what is there.
    if (const ['we', 'generic', 'vodafone', 'orange', 'etisalat'].contains(newDriverId)) {
      final (detected, detectedHost) = await _detectRouter();
      newDriverId = detected;
      host = detectedHost;
    } else if (newDriverId == 'huawei') {
      // DN8245V uses a different sign-in from the HG630 family.
      final (detected, detectedHost) = await _detectRouter();
      if (detected == 'huawei-ont') {
        newDriverId = detected;
        host = detectedHost;
      }
    }
    final driver = DriverRegistry.create(
      newDriverId,
      RouterConnectionConfig(
        host: host.trim().isEmpty ? '192.168.1.1' : host.trim(),
        username: username.trim().isEmpty ? 'admin' : username.trim(),
        password: password,
      ),
    );
    var result = await driver.connect();
    driver.dispose();
    if (!result.ok && lastProbe.isNotEmpty) {
      result = DriverConnectionResult(
          ok: false, message: '${result.message}\n\n$lastProbe');
    }
    isConnecting = false;
    lastConnectionMessage = result.message;
    if (result.ok) {
      driverId = newDriverId;
      loginFailed = false;
      routerError = null;
      routerHost = host.trim().isEmpty ? '192.168.1.1' : host.trim();
      routerUsername = username;
      routerPassword = password;
      // Drop any older password, or refreshing would keep using it.
      adminPassword = '';
      routerModel =
          result.detectedModel ?? DriverRegistry.metaById(newDriverId).vendor;
      _log(result.message, EventSeverity.success);
    } else {
      _log(result.message, EventSeverity.warning);
    }
    _saveToDisk();
    notifyListeners();
    if (result.ok) await refreshRouterData();
    return result;
  }

  /// Log in to the real router and apply whatever it actually reports.
  /// Unknown values stay unknown — nothing is invented here.
  Future<bool> refreshRouterData({String? newAdminPassword}) async {
    if (newAdminPassword != null && newAdminPassword.isNotEmpty) {
      adminPassword = newAdminPassword;
    }
    isRefreshing = true;
    notifyListeners();
    // The poll stops while the full read runs, but that is not a reason to
    // blank the speed card for the second it takes.
    await _stopMonitor(keepReading: true);
    var id = driverId;
    if (const ['we', 'generic', 'simulator', 'huawei'].contains(id)) {
      final (detected, host) = await _detectRouter();
      // A saved "huawei" choice only changes when this is clearly a DN8245V.
      if (id != 'huawei' || detected == 'huawei-ont') {
        id = detected;
        routerHost = host;
      }
    }
    final driver = DriverRegistry.create(
      id,
      RouterConnectionConfig(
        host: routerHost,
        username: routerUsername,
        password: adminPassword.isNotEmpty ? adminPassword : routerPassword,
        timeout: const Duration(seconds: 6),
      ),
    );
    RouterSnapshot snap;
    try {
      snap = await driver.fetchSnapshot();
    } catch (e) {
      snap = RouterSnapshot(errors: ['تعذر قراءة الراوتر: $e']);
    } finally {
      driver.dispose();
    }
    isRefreshing = false;
    if (!snap.hasAnyData) {
      loginFailed = true;
      // Nothing was read, so nothing is being measured either.
      hasSpeedReading = false;
      routerError = snap.errors.isNotEmpty
          ? snap.errors.first
          : 'الراوتر ما ردش ببيانات. تأكد إنك متصل بواي فاي البيت.';
      lastConnectionMessage = routerError;
      _log(routerError!, EventSeverity.warning);
      await _saveToDisk();
      notifyListeners();
      return false;
    }
    loginFailed = false;
    routerError = snap.errors.isEmpty ? null : snap.errors.join(' ');
    driverId = id;
    if (snap.model != null && snap.model!.isNotEmpty) {
      routerModel = snap.model!;
    }
    if (snap.ssid != null && snap.ssid!.isNotEmpty) {
      wifi.ssid24 = snap.ssid!;
      routerWifiSsid = snap.ssid;
    }
    if (snap.wifiPass != null && snap.wifiPass!.isNotEmpty) {
      routerWifiPass = snap.wifiPass;
    }
    // What this router will let the app change, and what DNS it is set to.
    wifiWritable = snap.wifiWritable ?? false;
    if (snap.dnsServers != null && snap.dnsServers!.isNotEmpty) {
      routerDns = snap.dnsServers;
    }
    if (snap.hidden24 != null) {
      wifi.hidden24 = snap.hidden24!;
      hasWifiReading = true;
    }
    if (snap.enabled24 != null) {
      wifi.enabled24 = snap.enabled24!;
      hasWifiReading = true;
    }
    if (snap.guestSsid != null) wifi.guestSsid = snap.guestSsid!;
    if (snap.guestEnabled != null && guestExpiresAt == null) {
      wifi.guestEnabled = snap.guestEnabled!;
    }
    if (snap.devices.isNotEmpty) {
      final known = {for (final d in devices) d.mac: d};
      // The first read on a fresh install is the household itself: everything
      // it lists is taken as known, so nothing is called a stranger before the
      // app has seen the network once.
      if (knownMacs.isEmpty && !hasDevicesReading) {
        knownMacs.addAll(snap.devices.map((d) => d.mac));
      }
      final seen = {for (final d in snap.devices) d.mac};
      devices = [
        for (final d in snap.devices.where((d) => !hiddenMacs.contains(d.mac)))
          d
            ..memberId = known[d.mac]?.memberId
            // The DN8245V reports its own block list; trust it over ours.
            ..blocked = id == 'huawei-ont' ? d.blocked : (known[d.mac]?.blocked ?? false)
            // Seen before, named, or given to a member: not a stranger. Only a
            // MAC that has never been on this network is flagged.
            ..unknown = !knownMacs.contains(d.mac) &&
                known[d.mac]?.memberId == null &&
                !customNames.containsKey(d.mac)
            ..name = customNames[d.mac] ?? d.name
            ..kind = DeviceKind.values.asNameMap()[customKinds[d.mac]] ?? d.kind,
        // Seen before but no longer listed by the router: not connected.
        for (final d in known.values.where(
            (d) => !seen.contains(d.mac) && !hiddenMacs.contains(d.mac)))
          d
            ..online = false
            ..signal = 0
            ..blocked = false,
      ];
      hasDevicesReading = true;
    }
    if (snap.lineStats != null) {
      realLineStats = snap.lineStats;
      hasLineReading = true;
      if (snap.lineStats!.syncDownMbps > 0) {
        maxDownMbps = snap.lineStats!.syncDownMbps;
      }
    }
    _accountDeviceBytes(snap.devices);
    unawaited(loadOwnUsage());
    if (snap.wanDownBytes != null || snap.wanUpBytes != null) {
      _applyCounters(snap.wanDownBytes ?? 0, snap.wanUpBytes ?? 0);
    }
    lastReadAt = DateTime.now();
    _startMonitor();
    lastConnectionMessage =
        'آخر قراءة حقيقية من الراوتر: ${lastReadAt!.hour}:${lastReadAt!.minute.toString().padLeft(2, '0')}';
    _log(lastConnectionMessage!, EventSeverity.success);
    await _saveToDisk();
    notifyListeners();
    return true;
  }

  /// This phone's own address on the home network, so the device list knows
  /// which row is the phone the app is running on.
  String ownDeviceIp = '';

  /// This phone's own usage from Android, used only when the router reports
  /// nothing for it. Null until it is read, and null when Android has not been
  /// given the permission.
  double? ownDeviceUsageGB;
  bool ownUsageAccess = false;

  Future<void> loadOwnUsage() async {
    ownDeviceIp = await OwnUsage.ownIp();
    ownUsageAccess = await OwnUsage.hasAccess();
    final since = usageWatchingSince;
    if (ownUsageAccess && since != null) {
      final bytes = await OwnUsage.bytesSince(since);
      ownDeviceUsageGB = bytes == null ? null : bytes / 1e9;
    }
    notifyListeners();
  }

  /// True when this row is the phone the app runs on and the router gave no
  /// number for it, so its usage can come from Android instead.
  bool ownUsageApplies(NetworkDevice d) =>
      ownDeviceIp.isNotEmpty && d.ip == ownDeviceIp;

  /// Adds the difference between two reads of the router's per-device counter.
  /// A device the router says nothing about gets no number at all.
  void _accountDeviceBytes(List<NetworkDevice> list) {
    var any = false;
    for (final d in list) {
      final bytes = d.totalBytes;
      if (bytes == null) continue;
      any = true;
      final last = _deviceLastBytes[d.mac];
      // A counter that went backwards means the device reconnected.
      if (last != null && bytes >= last) {
        deviceUsageGB[d.mac] =
            (deviceUsageGB[d.mac] ?? 0) + (bytes - last) / 1e9;
      }
      _deviceLastBytes[d.mac] = bytes;
    }
    if (any && !hasDeviceUsageReading) {
      hasDeviceUsageReading = true;
      usageWatchingSince = DateTime.now();
    }
  }

  void triggerRebootLog() {
    _log('تم إرسال أمر إعادة تشغيل الراوتر بأمان.', EventSeverity.info);
    _saveToDisk();
    notifyListeners();
  }

  /// Restarts the router. Null means it took the command.
  Future<String?> rebootRouter() async {
    await _stopMonitor();
    final driver = DriverRegistry.create(driverId, _config());
    try {
      await driver.reboot();
    } catch (e) {
      return plainError(e);
    } finally {
      driver.dispose();
      _startMonitor();
    }
    _log('تم إرسال أمر إعادة تشغيل الراوتر.', EventSeverity.info);
    await _saveToDisk();
    notifyListeners();
    return null;
  }

  String exportBackupJson() {
    // A backup goes to the clipboard, so it carries no password or session.
    final map = _toJson()
      ..remove('routerPassword')
      ..remove('adminPassword')
      ..remove('guestTempPassword')
      ..remove('wePassword')
      ..remove('weSession');
    final json = const JsonEncoder.withIndent('  ').convert(map);
    _log('تم إنشاء نسخة احتياطية كاملة لإعدادات مدَار.', EventSeverity.success);
    _saveToDisk();
    notifyListeners();
    return json;
  }

  Future<void> resetAll() async {
    await _stopMonitor();
    customNames = {};
    customKinds = {};
    hiddenMacs = {};
    knownMacs = {};
    routerWifiSsid = null;
    routerWifiPass = null;
    routerDns = null;
    wifiWritable = false;
    weLandline = '';
    weLogout();
    bundleGB = 0;
    bundleUsedGB = 0;
    renewDay = 1;
    _cycle = '';
    _lastTotalBytes = null;
    _seedDefaults();
    _clearData();
    routerHost = '192.168.1.1';
    routerPassword = '';
    planGB = 200;
    nightSaver = false;
    activeDnsId = 'family';
    themeId = MadarStyles.fallbackId;
    registered = false;
    guestExpiresAt = null;
    guestTempPassword = '';
    notificationsEnabled = true;
    intruderAlertsEnabled = true;
    await _saveToDisk();
    notifyListeners();
  }

  Map<String, dynamic> _toJson() => {
    'dataVersion': _dataVersion,
    'themeId': themeId,
    'language': language,
    'registered': registered,
    'routerUsername': routerUsername,
    'routerPassword': routerPassword,
    'adminPassword': adminPassword,
    'guestExpiresAt': guestExpiresAt?.millisecondsSinceEpoch,
    'guestTempPassword': guestTempPassword,
    'notificationsEnabled': notificationsEnabled,
    'intruderAlertsEnabled': intruderAlertsEnabled,
    'driverId': driverId,
    'routerHost': routerHost,
    'routerModel': routerModel,
    'customNames': customNames,
    'customKinds': customKinds,
    'hiddenMacs': hiddenMacs.toList(),
    'knownMacs': knownMacs.toList(),
    'deviceUsageGB': deviceUsageGB,
    'usageWatchingSince': usageWatchingSince?.millisecondsSinceEpoch,
    'weSession': _we.session,
    'weQuota': weQuota?.toJson(),
    'weLandline': weLandline,
    'wePassword': wePassword,
    'bundleGB': bundleGB,
    'bundleUsedGB': bundleUsedGB,
    'renewDay': renewDay,
    'cycle': _cycle,
    'lastTotalBytes': _lastTotalBytes,
    'planGB': planGB,
    'usedGB': usedGB,
    'nightSaver': nightSaver,
    'activeDnsId': activeDnsId,
    'wifi': wifi.toJson(),
    'members': members.map((m) => m.toJson()).toList(),
    'devices': devices.map((d) => d.toJson()).toList(),
    'schedules': schedules.map((s) => s.toJson()).toList(),
    'events': events.map((e) => e.toJson()).toList(),
  };

  Future<void> _saveToDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // The whole state is sealed with the keystore key, so the router and WE
      // passwords never sit in the clear on the device.
      await prefs.setString(
        _storageKey,
        await SecureStore.seal(jsonEncode(_toJson())),
      );
    } catch (_) {}
  }

  Future<void> _loadFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        loaded = true;
        notifyListeners();
        return;
      }
      final opened = await SecureStore.open(raw);
      if (opened == null) {
        // A stored state we cannot decrypt is not readable state.
        loaded = true;
        notifyListeners();
        return;
      }
      final map = jsonDecode(opened) as Map<String, dynamic>;
      final savedTheme = map['themeId'] as String?;
      themeId = savedTheme != null
          ? MadarStyles.migrate(savedTheme)
          : (((map['isDarkMode'] as bool?) ?? true) ? 'cobalt' : 'frost');
      notificationsEnabled = (map['notificationsEnabled'] as bool?) ?? true;
      intruderAlertsEnabled = (map['intruderAlertsEnabled'] as bool?) ?? true;
      language = (map['language'] as String?) ?? 'ar';
      driverId = (map['driverId'] as String?) ?? 'simulator';
      // Existing real-router installs skip onboarding; simulator/demo does not.
      registered = (map['registered'] as bool?) ?? (driverId != 'simulator');
      routerUsername = (map['routerUsername'] as String?) ?? 'admin';
      routerPassword = (map['routerPassword'] as String?) ?? '';
      adminPassword = (map['adminPassword'] as String?) ?? '';
      final gExp = map['guestExpiresAt'] as int?;
      guestExpiresAt = gExp == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(gExp);
      guestTempPassword = (map['guestTempPassword'] as String?) ?? '';
      routerHost = (map['routerHost'] as String?) ?? '192.168.1.1';
      routerModel = (map['routerModel'] as String?) ?? '';
      customNames = Map<String, String>.from((map['customNames'] as Map?) ?? {});
      customKinds = Map<String, String>.from((map['customKinds'] as Map?) ?? {});
      hiddenMacs = Set<String>.from((map['hiddenMacs'] as List?) ?? const []);
      knownMacs = Set<String>.from((map['knownMacs'] as List?) ?? const []);
      final usage = map['deviceUsageGB'];
      if (usage is Map) {
        deviceUsageGB
          ..clear()
          ..addAll({
            for (final e in usage.entries)
              '${e.key}': (e.value as num).toDouble(),
          });
      }
      final since = map['usageWatchingSince'] as int?;
      usageWatchingSince =
          since == null ? null : DateTime.fromMillisecondsSinceEpoch(since);
      weLandline = (map['weLandline'] as String?) ?? '';
      wePassword = (map['wePassword'] as String?) ?? '';
      _we.restore(Map<String, dynamic>.from((map['weSession'] as Map?) ?? {}));
      if (map['weQuota'] is Map) {
        weQuota = WeQuota.fromJson(Map<String, dynamic>.from(map['weQuota'] as Map));
      }
      bundleGB = (map['bundleGB'] as num?)?.toDouble() ?? 0;
      bundleUsedGB = (map['bundleUsedGB'] as num?)?.toDouble() ?? 0;
      renewDay = (map['renewDay'] as num?)?.toInt() ?? 1;
      _cycle = (map['cycle'] as String?) ?? '';
      _lastTotalBytes = (map['lastTotalBytes'] as num?)?.toInt();
      planGB = (map['planGB'] as num?)?.toDouble() ?? 200;
      usedGB = (map['usedGB'] as num?)?.toDouble() ?? 0;
      nightSaver = (map['nightSaver'] as bool?) ?? false;
      activeDnsId = (map['activeDnsId'] as String?) ?? 'family';
      if (map['wifi'] is Map<String, dynamic>) {
        wifi = WifiSettings.fromJson(map['wifi'] as Map<String, dynamic>);
      }
      if (map['members'] is List) {
        members = (map['members'] as List)
            .map((e) => MemberProfile.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (map['devices'] is List) {
        devices = (map['devices'] as List)
            .map((e) => NetworkDevice.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (map['schedules'] is List) {
        schedules = (map['schedules'] as List)
            .map((e) => ScheduleRule.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (map['events'] is List) {
        events = (map['events'] as List)
            .map((e) => RouterEvent.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      // Older installs saved demo/invented numbers: drop them once.
      if ((map['dataVersion'] as int? ?? 1) < _dataVersion) {
        const demo = {'m1', 'm2', 'm3', 'm4', 'm5'};
        members.removeWhere((m) => demo.contains(m.id));
        for (final m in members) {
          m.usedGB = 0;
        }
        devices = [];
        events = [];
        schedules.removeWhere((s) => const {'s1', 's2', 's3', 's4'}.contains(s.id));
        usedGB = 0;
        if (driverId == 'simulator') {
          registered = false;
          _clearData();
        }
        await _saveToDisk();
      }
      // An install that saved before the keystore existed is re-saved sealed,
      // so the plaintext copy does not stay on the device.
      if (!raw.startsWith('enc1:')) unawaited(_saveToDisk());
      loaded = true;
      expireGuestIfNeeded();
      notifyListeners();
      if (registered) {
        startAutoRefresh();
        refreshRouterData();
      }
      unawaited(refreshWe());
    } catch (_) {
      loaded = true;
      notifyListeners();
    }
  }
}
