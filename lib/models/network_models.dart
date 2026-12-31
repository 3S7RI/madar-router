enum QuotaAction { notify, throttle, block }

enum DeviceKind { phone, laptop, tv, console, tablet, unknown }

enum EventSeverity { info, success, warning, error }

class RouterCapabilities {
  const RouterCapabilities({
    required this.perDeviceQuota,
    required this.perDeviceSpeedLimit,
    required this.macFiltering,
    required this.guestWifi,
    required this.dnsConfig,
    required this.dslDiagnostics,
    required this.backupRestore,
    required this.reboot,
    required this.wifiSettings,
  });

  final bool perDeviceQuota;
  final bool perDeviceSpeedLimit;
  final bool macFiltering;
  final bool guestWifi;
  final bool dnsConfig;
  final bool dslDiagnostics;
  final bool backupRestore;
  final bool reboot;
  final bool wifiSettings;
}

class RouterDriverMeta {
  const RouterDriverMeta({
    required this.id,
    required this.vendor,
    required this.name,
    required this.models,
    required this.quotaSummary,
    required this.isExactQuota,
    required this.defaultHost,
    required this.capabilities,
  });

  final String id;
  final String vendor;
  final String name;
  final List<String> models;
  final String quotaSummary;
  final bool isExactQuota;
  final String defaultHost;
  final RouterCapabilities capabilities;
}

class MemberProfile {
  MemberProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.monthlyGB,
    required this.dailyGB,
    required this.usedGB,
    required this.action,
    required this.paused,
    required this.colorValue,
  });

  final String id;
  String name;
  String role;
  double monthlyGB;
  double dailyGB;
  double usedGB;
  QuotaAction action;
  bool paused;
  int colorValue;

  double get percent =>
      monthlyGB <= 0 ? 0 : (usedGB / monthlyGB * 100).clamp(0, 100);
  double get remainingGB => (monthlyGB - usedGB).clamp(0, monthlyGB);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'monthlyGB': monthlyGB,
        'dailyGB': dailyGB,
        'usedGB': usedGB,
        'action': action.name,
        'paused': paused,
        'colorValue': colorValue,
      };

  factory MemberProfile.fromJson(Map<String, dynamic> json) => MemberProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        role: (json['role'] as String?) ?? 'عضو',
        monthlyGB: (json['monthlyGB'] as num).toDouble(),
        dailyGB: (json['dailyGB'] as num).toDouble(),
        usedGB: (json['usedGB'] as num).toDouble(),
        action: QuotaAction.values.firstWhere(
          (e) => e.name == json['action'],
          orElse: () => QuotaAction.notify,
        ),
        paused: (json['paused'] as bool?) ?? false,
        colorValue: (json['colorValue'] as int?) ?? 0xFF10B981,
      );
}

class NetworkDevice {
  NetworkDevice({
    required this.mac,
    required this.name,
    required this.vendor,
    required this.kind,
    required this.ip,
    required this.memberId,
    required this.online,
    required this.blocked,
    required this.unknown,
    required this.signal,
    required this.downMbps,
    required this.usedGB,
    required this.limitMbps,
    this.totalBytes,
    this.connectedSince,
  });

  final String mac;
  String name;
  String vendor;
  DeviceKind kind;
  String ip;
  String? memberId;
  bool online;
  bool blocked;
  bool unknown;
  int signal;
  double downMbps;
  double usedGB;
  int limitMbps; // 0 = unlimited

  /// The router's own byte counter for this device, when it reports one.
  /// Null means the router says nothing about this device's traffic.
  int? totalBytes;

  /// When the router says this device joined. Null when it does not say.
  DateTime? connectedSince;

  /// True only when the router reported a rate for this device just now.
  bool hasRate = false;

  double get effectiveDownMbps {
    if (blocked || !online) return 0;
    if (limitMbps > 0 && downMbps > limitMbps) return limitMbps.toDouble();
    return downMbps;
  }

  Map<String, dynamic> toJson() => {
        'mac': mac,
        'name': name,
        'vendor': vendor,
        'kind': kind.name,
        'ip': ip,
        'memberId': memberId,
        'online': online,
        'blocked': blocked,
        'unknown': unknown,
        'signal': signal,
        'downMbps': downMbps,
        'usedGB': usedGB,
        'limitMbps': limitMbps,
        'totalBytes': totalBytes,
        'connectedSince': connectedSince?.millisecondsSinceEpoch,
      };

  factory NetworkDevice.fromJson(Map<String, dynamic> json) => NetworkDevice(
        mac: json['mac'] as String,
        name: json['name'] as String,
        vendor: (json['vendor'] as String?) ?? 'غير محدد',
        kind: DeviceKind.values.firstWhere(
          (e) => e.name == json['kind'],
          orElse: () => DeviceKind.phone,
        ),
        ip: (json['ip'] as String?) ?? '192.168.1.2',
        memberId: json['memberId'] as String?,
        online: (json['online'] as bool?) ?? true,
        blocked: (json['blocked'] as bool?) ?? false,
        unknown: (json['unknown'] as bool?) ?? false,
        signal: (json['signal'] as int?) ?? 0,
        downMbps: (json['downMbps'] as num?)?.toDouble() ?? 0,
        usedGB: (json['usedGB'] as num?)?.toDouble() ?? 0,
        limitMbps: (json['limitMbps'] as int?) ?? 0,
        totalBytes: (json['totalBytes'] as num?)?.toInt(),
        connectedSince: json['connectedSince'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (json['connectedSince'] as num).toInt(),
              ),
      );
}

class WifiSettings {
  WifiSettings({
    required this.ssid24,
    required this.pass24,
    required this.channel24,
    required this.hidden24,
    required this.enabled24,
    required this.ssid5,
    required this.pass5,
    required this.channel5,
    required this.hidden5,
    required this.enabled5,
    required this.maxClients,
    required this.guestEnabled,
    required this.guestSsid,
    required this.guestPass,
  });

  String ssid24;
  String pass24;
  String channel24;
  bool hidden24;
  bool enabled24;
  String ssid5;
  String pass5;
  String channel5;
  bool hidden5;
  bool enabled5;
  int maxClients;
  bool guestEnabled;
  String guestSsid;
  String guestPass;

  String get qrPayload {
    final ssid = guestEnabled ? guestSsid : ssid24;
    final pass = guestEnabled ? guestPass : pass24;
    final safeSsid = ssid.replaceAll(';', r'\;').replaceAll(':', r'\:');
    final safePass = pass.replaceAll(';', r'\;').replaceAll(':', r'\:');
    return 'WIFI:T:WPA;S:$safeSsid;P:$safePass;;';
  }

  Map<String, dynamic> toJson() => {
        'ssid24': ssid24,
        'pass24': pass24,
        'channel24': channel24,
        'hidden24': hidden24,
        'enabled24': enabled24,
        'ssid5': ssid5,
        'pass5': pass5,
        'channel5': channel5,
        'hidden5': hidden5,
        'enabled5': enabled5,
        'maxClients': maxClients,
        'guestEnabled': guestEnabled,
        'guestSsid': guestSsid,
        'guestPass': guestPass,
      };

  factory WifiSettings.fromJson(Map<String, dynamic> json) => WifiSettings(
        ssid24: json['ssid24'] as String,
        pass24: json['pass24'] as String,
        channel24: (json['channel24'] as String?) ?? '6',
        hidden24: (json['hidden24'] as bool?) ?? false,
        enabled24: (json['enabled24'] as bool?) ?? true,
        ssid5: json['ssid5'] as String,
        pass5: json['pass5'] as String,
        channel5: (json['channel5'] as String?) ?? '36',
        hidden5: (json['hidden5'] as bool?) ?? false,
        enabled5: (json['enabled5'] as bool?) ?? true,
        maxClients: (json['maxClients'] as int?) ?? 16,
        guestEnabled: (json['guestEnabled'] as bool?) ?? false,
        guestSsid: (json['guestSsid'] as String?) ?? '',
        guestPass: (json['guestPass'] as String?) ?? '',
      );
}

class DnsPreset {
  const DnsPreset({
    required this.id,
    required this.name,
    required this.badge,
    required this.provider,
    required this.description,
    required this.primary,
    required this.secondary,
    required this.basePingMs,
  });

  final String id;
  final String name;
  final String badge;
  final String provider;
  final String description;
  final String primary;
  final String secondary;
  final int basePingMs;
}

class LineStats {
  const LineStats({
    required this.snrDown,
    required this.snrUp,
    required this.attenuationDown,
    required this.attenuationUp,
    required this.syncDownMbps,
    required this.syncUpMbps,
    required this.maxDownMbps,
    required this.crcErrors,
    required this.uptimeHours,
  });

  final double snrDown;
  final double snrUp;
  final double attenuationDown;
  final double attenuationUp;
  final double syncDownMbps;
  final double syncUpMbps;
  final double maxDownMbps;
  final int crcErrors;
  final int uptimeHours;
}

class LineDiagnosis {
  const LineDiagnosis({
    required this.score,
    required this.grade,
    required this.severity,
    required this.summary,
    required this.efficiencyPct,
    required this.stats,
    required this.issues,
    required this.tips,
  });

  final int score;
  final String grade;
  final EventSeverity severity;
  final String summary;
  final int efficiencyPct;
  final LineStats stats;
  final List<String> issues;
  final List<String> tips;
}

class ScheduleRule {
  ScheduleRule({
    required this.id,
    required this.title,
    required this.target,
    required this.days,
    required this.timeRange,
    required this.actionLabel,
    required this.enabled,
  });

  final String id;
  String title;
  String target;
  String days;
  String timeRange;
  String actionLabel;
  bool enabled;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'target': target,
        'days': days,
        'timeRange': timeRange,
        'actionLabel': actionLabel,
        'enabled': enabled,
      };

  factory ScheduleRule.fromJson(Map<String, dynamic> json) => ScheduleRule(
        id: json['id'] as String,
        title: json['title'] as String,
        target: json['target'] as String,
        days: json['days'] as String,
        timeRange: json['timeRange'] as String,
        actionLabel: json['actionLabel'] as String,
        enabled: (json['enabled'] as bool?) ?? true,
      );
}

class RouterEvent {
  const RouterEvent({
    required this.timestamp,
    required this.severity,
    required this.message,
  });

  final String timestamp;
  final EventSeverity severity;
  final String message;

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp,
        'severity': severity.name,
        'message': message,
      };

  factory RouterEvent.fromJson(Map<String, dynamic> json) => RouterEvent(
        timestamp: json['timestamp'] as String,
        severity: EventSeverity.values.firstWhere(
          (e) => e.name == json['severity'],
          orElse: () => EventSeverity.info,
        ),
        message: json['message'] as String,
      );
}

class QuotaForecast {
  const QuotaForecast({
    required this.usedGB,
    required this.planGB,
    required this.remainingGB,
    required this.percentUsed,
    required this.daysLeft,
    required this.avgDailyGB,
    required this.safeDailyGB,
    required this.deficitDays,
    required this.willFinishEarly,
  });

  final double usedGB;
  final double planGB;
  final double remainingGB;
  final int percentUsed;
  final int daysLeft;
  final double avgDailyGB;
  final double safeDailyGB;
  final int deficitDays;
  final bool willFinishEarly;
}

/// Real data read from the router in one session. Null/empty = not read.
class RouterSnapshot {
  const RouterSnapshot({
    this.model,
    this.devices = const [],
    this.lineStats,
    this.ssid,
    this.wifiPass,
    this.wifiWritable,
    this.dnsServers,
    this.guestSsid,
    this.guestEnabled,
    this.wanDownBytes,
    this.wanUpBytes,
    this.hidden24,
    this.enabled24,
    this.uptimeSeconds,
    this.errors = const [],
  });

  final String? model;
  final List<NetworkDevice> devices;
  final LineStats? lineStats;
  final String? ssid;

  /// The Wi-Fi key the router itself reports, when the firmware lets it be
  /// read. Null means the router did not say, which is shown as unknown.
  final String? wifiPass;

  /// True only when this router answered with a Wi-Fi form the app can write
  /// back to. Null or false means it cannot, and the app hides the control
  /// instead of showing a button that pretends to save.
  final bool? wifiWritable;

  /// The DNS servers the router itself is configured with, when it reports
  /// them. Null means it did not say.
  final List<String>? dnsServers;
  final String? guestSsid;
  final bool? guestEnabled;
  final int? wanDownBytes;
  final int? wanUpBytes;

  /// What the router itself says about its 2.4 GHz network. Null means the
  /// router did not report it, which the UI shows as unknown, never as a guess.
  final bool? hidden24;
  final bool? enabled24;
  final int? uptimeSeconds;
  final List<String> errors;

  bool get hasAnyData =>
      devices.isNotEmpty ||
      lineStats != null ||
      ssid != null ||
      wanDownBytes != null;
}
