import 'package:material_ui/material_ui.dart';

import '../core/quota_engine.dart';
import '../models/network_models.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';
import '../widgets/insight_widgets.dart';
import '../widgets/theme_layouts.dart';

/// تقارير الاستهلاك: توقع الباقة، الأرقام اليومية، توزيع الحصص، وأكبر المستهلكين.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, required this.controller});

  final MadarController controller;

  static String gb(double v) =>
      v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  /// The same source the home tab reads: the package WE reported when there
  /// is one, and the numbers he typed only as a fallback.
  double get _plan => controller.weQuota?.total ?? controller.bundleGB;
  double get _used => controller.weQuota?.used ?? controller.bundleUsedGB;
  bool get _hasPlan => _plan > 0;

  QuotaForecast get _forecast => QuotaEngine.forecast(
        usedGB: _used,
        planGB: _plan,
        cycleDay: controller.cycleDay,
        cycleLength: controller.cycleLength,
      );

  @override
  Widget build(BuildContext context) {
    final f = _forecast;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        _hero(context, f),
        const SizedBox(height: 12),
        _kpis(context, f),
        const SizedBox(height: 12),
        _allocation(context),
        const SizedBox(height: 12),
        _topDevices(context),
        const SizedBox(height: 12),
        _advice(context, f),
      ],
    );
  }

  Widget _hero(BuildContext context, QuotaForecast f) {
    final c = controller;
    final p = c.palette;
    final fraction = f.planGB <= 0 ? 0.0 : f.usedGB / f.planGB;
    final color = f.percentUsed >= 90
        ? MadarColors.error
        : f.percentUsed >= 75
            ? MadarColors.warning
            : p.primary;
    final warn = f.willFinishEarly;
    final headline = f.planGB <= 0
        ? 'اكتب سعة باقتك عشان نحسبلك التوقع'
        : warn
            ? 'متوقع تخلص قبل التجديد بـ ${f.deficitDays} يوم'
            : 'الباقة هتكفي لحد يوم التجديد';
    final headlineColor = f.planGB <= 0
        ? p.muted
        : warn
            ? MadarColors.warning
            : MadarColors.success;

    return Card(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(p.cardRadius),
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [color.withValues(alpha: 0.16), p.card],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'الدورة الحالية',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: p.onSurface,
                    ),
                  ),
                ),
                SoftPill(
                  label: 'يوم ${c.cycleDay} من ${c.cycleLength}',
                  color: p.primary,
                  icon: Icons.calendar_month_rounded,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ThemeGauge(
                  layout: layoutOf(c.themeId),
                  fraction: fraction,
                  color: color,
                  track: p.cardAlt,
                  size: 138,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${f.percentUsed}%',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          height: 1.05,
                        ),
                      ),
                      Text(
                        'مستهلك',
                        style: TextStyle(fontSize: 11, color: p.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${gb(f.usedGB)} من ${gb(f.planGB)} جيجا',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      MeterBar(
                        fraction: fraction,
                        color: color,
                        track: p.cardAlt,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            warn
                                ? Icons.trending_down_rounded
                                : f.planGB <= 0
                                    ? Icons.info_outline_rounded
                                    : Icons.check_circle_rounded,
                            size: 15,
                            color: headlineColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              headline,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.3,
                                fontWeight: FontWeight.w700,
                                color: headlineColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpis(BuildContext context, QuotaForecast f) {
    final p = controller.palette;
    Widget pair(Widget a, Widget b) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: a),
              const SizedBox(width: 10),
              Expanded(child: b),
            ],
          ),
        );
    return Column(
      children: [
        pair(
          StatTile(
            icon: Icons.speed_rounded,
            label: 'متوسط الاستهلاك اليومي',
            value: _hasPlan ? '${gb(f.avgDailyGB)} جيجا' : '—',
            color: p.primary,
            caption: _hasPlan ? 'من بداية الدورة' : 'محتاجين قراءة من الراوتر',
          ),
          StatTile(
            icon: Icons.shield_moon_outlined,
            label: 'الحد اليومي الآمن',
            value: _hasPlan ? '${gb(f.safeDailyGB)} جيجا' : '—',
            color: MadarColors.success,
            caption: _hasPlan ? 'محسوب من الباقة والأيام الباقية' : 'محتاجين قراءة من الراوتر',
          ),
        ),
        const SizedBox(height: 10),
        pair(
          StatTile(
            icon: Icons.data_usage_rounded,
            label: 'المتبقي في الباقة',
            value: _hasPlan ? '${gb(f.remainingGB)} جيجا' : '—',
            color: p.secondary,
            caption: _hasPlan ? '${100 - f.percentUsed}% من الباقة' : 'محتاجين قراءة من الراوتر',
          ),
          StatTile(
            icon: Icons.event_available_rounded,
            label: 'أيام متبقية',
            value: controller.weQuota?.daysLeft != null
                ? '${controller.weQuota!.daysLeft} يوم'
                : _hasPlan
                    ? '${f.daysLeft} يوم'
                    : '—',
            color: MadarColors.warning,
            caption: controller.weQuota?.daysLeft != null
                ? 'من WE'
                : _hasPlan
                    ? 'محسوبة من يوم التجديد'
                    : 'محتاجين قراءة من الراوتر',
          ),
        ),
      ],
    );
  }

  Widget _allocation(BuildContext context) {
    final c = controller;
    final p = c.palette;
    final plan = c.bundleGB <= 0 ? 0.0 : c.bundleGB;
    final allocated = c.totalAllocatedGB;
    final unallocated = (plan - allocated).clamp(0.0, plan);
    final segments = <(double, Color)>[
      for (final m in c.members) (m.monthlyGB, Color(m.colorValue)),
      if (unallocated > 0) (unallocated, p.cardAlt),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'توزيع الحصص على الأعضاء',
              trailing: Text(
                plan <= 0 ? '—' : '${gb(allocated)} / ${gb(plan)} جيجا',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.muted,
                ),
              ),
            ),
            const SizedBox(height: 4),
            StackedShareBar(
              segments: segments,
              total: plan <= 0 ? 1 : plan,
              track: p.cardAlt,
              height: 12,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _legend(p.primary, 'موزّع ${gb(allocated)} جيجا'),
                const SizedBox(width: 14),
                _legend(
                  p.muted,
                  plan <= 0
                      ? 'مفيش سعة محددة'
                      : 'غير موزّع ${gb(unallocated)} جيجا',
                ),
              ],
            ),
            if (c.members.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  'لسه مفيش أعضاء. ضيف أفراد البيت من صفحة الأعضاء وحدد لكل واحد حصته.',
                  style: TextStyle(fontSize: 12, color: p.muted, height: 1.4),
                ),
              )
            else ...[
              const SizedBox(height: 6),
              for (final m in c.members) _memberRow(context, m),
            ],
          ],
        ),
      ),
    );
  }

  Widget _legend(Color color, String label) => Expanded(
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: controller.palette.muted),
              ),
            ),
          ],
        ),
      );

  Widget _memberRow(BuildContext context, MemberProfile m) {
    final p = controller.palette;
    final color = Color(m.colorValue);
    final actionLabel = switch (m.action) {
      QuotaAction.notify => 'تنبيه فقط',
      QuotaAction.throttle => 'إبطاء',
      QuotaAction.block => 'فصل تلقائي',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  m.name.isEmpty ? '؟' : m.name.characters.first,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: color,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${m.role} • $actionLabel',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: p.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${gb(m.usedGB)} / ${gb(m.monthlyGB)}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                  Text(
                    m.paused
                        ? 'موقوف مؤقتًا'
                        : 'فاضل ${gb(m.remainingGB)} جيجا',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: m.paused ? MadarColors.warning : p.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 7),
          MeterBar(
            fraction: m.monthlyGB <= 0 ? 0 : m.usedGB / m.monthlyGB,
            color: m.percent >= 100
                ? MadarColors.error
                : m.percent >= 80
                    ? MadarColors.warning
                    : color,
            track: p.cardAlt,
            height: 6,
          ),
        ],
      ),
    );
  }

  Widget _topDevices(BuildContext context) {
    final c = controller;
    final p = c.palette;
    final devices = [...c.devices]..sort((a, b) => b.usedGB.compareTo(a.usedGB));
    final top = devices.where((d) => d.usedGB > 0).take(5).toList();
    final max = top.isEmpty ? 1.0 : top.first.usedGB;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'أكثر الأجهزة استهلاكًا',
              trailing: Text(
                '${devices.length} جهاز',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.muted,
                ),
              ),
            ),
            if (top.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'لسه مفيش استهلاك متسجل لكل جهاز. مدار بيجمعها من الراوتر.',
                  style: TextStyle(fontSize: 12, color: p.muted, height: 1.4),
                ),
              ),
            for (final d in top)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Icon(
                      switch (d.kind) {
                        DeviceKind.phone => Icons.smartphone_rounded,
                        DeviceKind.laptop => Icons.laptop_mac_rounded,
                        DeviceKind.tv => Icons.tv_rounded,
                        DeviceKind.console => Icons.sports_esports_rounded,
                        DeviceKind.tablet => Icons.tablet_android_rounded,
                        DeviceKind.unknown => Icons.warning_amber_rounded,
                      },
                      size: 17,
                      color: d.unknown ? MadarColors.warning : p.primary,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 5),
                          MeterBar(
                            fraction: d.usedGB / max,
                            color: p.primary,
                            track: p.cardAlt,
                            height: 5,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${gb(d.usedGB)} جيجا',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _advice(BuildContext context, QuotaForecast f) {
    final p = controller.palette;
    final warn = f.willFinishEarly;
    final color = f.planGB <= 0
        ? p.primary
        : warn
            ? MadarColors.warning
            : MadarColors.success;
    final text = f.planGB <= 0
        ? 'افتح كارت الباقة في الرئيسية واكتب السعة ويوم التجديد، وبعدها مدار هيحسبلك توقع دقيق كل ما تقرا من الراوتر.'
        : warn
            ? 'بمعدل ${gb(f.avgDailyGB)} جيجا في اليوم الباقة هتخلص قبل الميعاد. لو خلّيت الحد اليومي ${gb(f.safeDailyGB)} جيجا هتوصل ليوم التجديد بأمان.'
            : 'استهلاكك اليومي ${gb(f.avgDailyGB)} جيجا وأنت في الأمان. تقدر تصرف لحد ${gb(f.safeDailyGB)} جيجا في اليوم من غير ما الباقة تخلص.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              warn ? Icons.lightbulb_outline_rounded : Icons.verified_rounded,
              color: color,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'نصيحة مدار',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    text,
                    style: const TextStyle(fontSize: 12, height: 1.45),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
