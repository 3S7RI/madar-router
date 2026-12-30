import 'package:material_ui/material_ui.dart';

import '../core/quota_engine.dart';
import '../models/network_models.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';
import '../widgets/insight_widgets.dart';
import '../widgets/madar_logo.dart';

/// مركز النشاط: حالة الاتصال، التنبيهات اللي محتاجة تصرف، وسجل أحداث الراوتر.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.controller});

  final MadarController controller;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String _filter = 'all';

  MadarController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    final p = c.palette;
    final alerts = _alerts();
    final events = c.events
        .where((e) => _filter == 'all' || e.severity.name == _filter)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('مركز النشاط')),
      body: ThemedBackground(
        palette: p,
        child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        _statusCard(context),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'محتاج انتباهك',
                  accent: alerts.isEmpty ? MadarColors.success : MadarColors.warning,
                  trailing: SoftPill(
                    label: '${alerts.length}',
                    color: alerts.isEmpty ? MadarColors.success : MadarColors.warning,
                  ),
                ),
                if (alerts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_rounded,
                            color: MadarColors.success, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'مفيش أي حاجة محتاجة تدخل منك دلوقتي. مدار بيمسح الشبكة وبيبلغك أول ما يحصل جديد.',
                            style: TextStyle(
                                fontSize: 12, height: 1.45, color: p.muted),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final a in alerts) _alertTile(context, a),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('سجل الأحداث'),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip('all', 'الكل'),
                      const SizedBox(width: 8),
                      _chip('warning', 'تحذيرات'),
                      const SizedBox(width: 8),
                      _chip('error', 'أخطاء'),
                      const SizedBox(width: 8),
                      _chip('success', 'نجاح'),
                      const SizedBox(width: 8),
                      _chip('info', 'معلومات'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (events.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: Text(
                        c.events.isEmpty
                            ? 'لسه مفيش أحداث. أول ما مدار يقرا من الراوتر هتلاقي السجل هنا.'
                            : 'مفيش أحداث في التصنيف ده.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: p.muted),
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < events.length; i++)
                    _eventTile(context, events[i], i == events.length - 1),
              ],
            ),
          ),
        ),
      ],
        ),
      ),
    );
  }

  Widget _chip(String id, String label) {
    final p = c.palette;
    final selected = _filter == id;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = id),
      labelStyle: TextStyle(
        fontSize: 11.5,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        color: selected ? p.onSurface : p.muted,
      ),
      selectedColor: p.primary.withValues(alpha: 0.18),
      backgroundColor: p.cardAlt,
      side: BorderSide(color: selected ? p.primary : p.border),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _statusCard(BuildContext context) {
    final p = c.palette;
    final failed = c.loginFailed;
    final color = failed ? MadarColors.error : MadarColors.success;
    final at = c.lastReadAt;
    final clock = at == null
        ? '—'
        : '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    failed ? Icons.cloud_off_rounded : Icons.wifi_tethering_rounded,
                    color: color,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.isRefreshing
                            ? 'بينما نقرأ من الراوتر...'
                            : failed
                                ? 'مش قادرين نوصل بالراوتر'
                                : 'متصل بالراوتر',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: failed ? color : p.onSurface,
                        ),
                      ),
                      Text(
                        '${c.routerModel} • ${c.routerHost}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: p.muted),
                      ),
                    ],
                  ),
                ),
                SoftPill(
                  label: 'آخر قراءة $clock',
                  color: failed ? MadarColors.error : p.primary,
                  icon: Icons.schedule_rounded,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    icon: Icons.devices_rounded,
                    label: 'أجهزة نشطة',
                    value: '${c.activeDevices.length}',
                    color: p.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    icon: Icons.person_search_rounded,
                    label: 'أجهزة غريبة',
                    value: '${c.intruders.length}',
                    color: c.intruders.isEmpty
                        ? MadarColors.success
                        : MadarColors.error,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    icon: Icons.schedule_rounded,
                    label: 'قواعد مفعّلة',
                    value: '${c.schedules.where((s) => s.enabled).length}',
                    color: p.secondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<_Alert> _alerts() {
    final out = <_Alert>[];
    for (final d in c.intruders) {
      out.add(_Alert(
        icon: Icons.person_search_rounded,
        color: MadarColors.error,
        title: 'جهاز غريب على الشبكة',
        subtitle: '${d.name} • ${d.ip.isEmpty ? d.mac : d.ip}',
        action: 'احظر',
        onAction: () => _block(context, d),
      ));
    }
    final f = QuotaEngine.forecast(
      usedGB: c.bundleUsedGB,
      planGB: c.bundleGB,
      cycleDay: c.cycleDay,
      cycleLength: c.cycleLength,
    );
    if (f.planGB > 0 && f.willFinishEarly) {
      out.add(_Alert(
        icon: Icons.data_usage_rounded,
        color: MadarColors.warning,
        title: 'الباقة هتخلص قبل التجديد',
        subtitle: 'متوقع ناقص ${f.deficitDays} يوم بمعدل ${f.avgDailyGB.toStringAsFixed(1)} جيجا يوميًا',
      ));
    }
    for (final m in c.members) {
      if (m.percent >= 80) {
        out.add(_Alert(
          icon: Icons.speed_rounded,
          color: m.percent >= 100 ? MadarColors.error : MadarColors.warning,
          title: m.percent >= 100
              ? '${m.name} خلص حصته'
              : '${m.name} قرب يخلص حصته',
          subtitle: 'استهلك ${m.usedGB.toStringAsFixed(1)} من ${m.monthlyGB.toStringAsFixed(0)} جيجا (${m.percent.round()}%)',
        ));
      }
    }
    final line = c.hasLineReading ? c.lineDiagnosis : null;
    if (line != null && line.score < 60) {
      out.add(_Alert(
        icon: Icons.monitor_heart_outlined,
        color: MadarColors.warning,
        title: 'دكتور الخط شايف مشكلة',
        subtitle: '${line.grade} • ${line.score}/100',
      ));
    }
    if (c.wifi.guestEnabled && c.guestExpired) {
      out.add(_Alert(
        icon: Icons.timer_off_outlined,
        color: MadarColors.warning,
        title: 'شبكة الضيف خلص وقتها',
        subtitle: 'الباسورد المؤقت انتهى — اقفلها أو جدد الوقت',
      ));
    }
    return out;
  }

  Future<void> _block(BuildContext context, NetworkDevice d) async {
    final err = await c.setDeviceBlocked(d.mac, true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'تم حظر ${d.name}')),
    );
  }

  Widget _alertTile(BuildContext context, _Alert a) {
    final p = c.palette;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: a.color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: a.color.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(a.icon, color: a.color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    a.subtitle,
                    style: TextStyle(fontSize: 11, color: p.muted, height: 1.35),
                  ),
                ],
              ),
            ),
            if (a.action != null)
              TextButton(
                onPressed: a.onAction,
                child: Text(a.action!),
              ),
          ],
        ),
      ),
    );
  }

  Widget _eventTile(BuildContext context, RouterEvent e, bool last) {
    final p = c.palette;
    final color = switch (e.severity) {
      EventSeverity.error => MadarColors.error,
      EventSeverity.warning => MadarColors.warning,
      EventSeverity.success => MadarColors.success,
      EventSeverity.info => p.primary,
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: p.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.message,
                    style: const TextStyle(fontSize: 12.5, height: 1.4),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    e.timestamp,
                    style: TextStyle(fontSize: 10.5, color: p.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Alert {
  const _Alert({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String? action;
  final VoidCallback? onAction;
}
