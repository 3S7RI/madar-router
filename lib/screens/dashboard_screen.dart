import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_strings.dart';
import '../core/qr_crypto.dart';
import '../models/network_models.dart';
import 'guest_qr_screen.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';
import '../widgets/speed_chart.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onNavigate,
  });

  final MadarController controller;
  final void Function(int tabIndex, {int? networkSubTab}) onNavigate;

  @override
  Widget build(BuildContext context) {
    final fc = controller.forecast;
    final line = controller.lineDiagnosis;
    final intruders = controller.intruders;
    final scheme = Theme.of(context).colorScheme;
    final gaugeColor = fc.percentUsed >= 90
        ? MadarColors.error
        : fc.percentUsed >= 75
        ? MadarColors.warning
        : scheme.primary;

    final sortedMembers = [...controller.members]
      ..sort((a, b) => b.percent.compareTo(a.percent));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  controller.loginFailed
                      ? Icons.cloud_off_rounded
                      : Icons.router_rounded,
                  color: controller.loginFailed
                      ? MadarColors.error
                      : MadarColors.success,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    controller.isRefreshing
                        ? 'جاري تسجيل الدخول على الراوتر وقراءة البيانات...'
                        : controller.loginFailed
                        ? (controller.routerError ??
                              'تعذر تسجيل الدخول على الراوتر')
                        : controller.lastReadAt != null
                        ? 'آخر قراءة حقيقية: ${controller.lastReadAt!.hour}:${controller.lastReadAt!.minute.toString().padLeft(2, '0')} • ${controller.devices.length} جهاز من الراوتر${controller.routerError != null ? '\n${controller.routerError}' : ''}'
                        : 'لسه ما قريناش من الراوتر، دوس تحديث فوق',
                    style: const TextStyle(fontSize: 12.5, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (intruders.isNotEmpty) ...[
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                controller.palette.cardRadius,
              ),
              side: const BorderSide(color: MadarColors.error),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: MadarColors.error.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: MadarColors.error,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'تنبيه أمان: جهاز غريب متصل',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: MadarColors.error,
                          ),
                        ),
                        Text(
                          '${intruders.first.ip} • ${intruders.first.mac}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: scheme.onSurface.withValues(alpha: 0.7),
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: MadarColors.error,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () {
                      controller.setDeviceBlocked(intruders.first.mac, true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم حظر الجهاز الغريب فوراً'),
                        ),
                      );
                    },
                    child: const Text('حظر'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Hero Bundle Overview Card
        if (!controller.hasUsageReading)
          const _NoReading(
            title: 'استهلاك الباقة الشهرية',
            icon: Icons.data_usage_rounded,
          )
        else
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'استهلاك منذ تشغيل الراوتر',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: scheme.onSurface.withValues(
                                    alpha: 0.65,
                                  ),
                                ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                (controller.wanUsedGB ?? fc.usedGB).toStringAsFixed(2),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'GB',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: scheme.onSurface.withValues(
                                        alpha: 0.6,
                                      ),
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'ده عدّاد الراوتر من آخر تشغيل، مش استهلاك الباقة الشهري',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    BundleGauge(
                      percent: fc.percentUsed,
                      color: gaugeColor,
                      strokeWidth: controller.palette.gaugeWidth,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        fc.willFinishEarly
                            ? Icons.trending_up_rounded
                            : Icons.verified_rounded,
                        size: 20,
                        color: fc.willFinishEarly
                            ? MadarColors.warning
                            : MadarColors.success,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'الراوتر مش بيطلع استهلاك الباقة الشهري، فمش هنعرض رقم متألف. العدّاد اللي فوق من آخر مرة الراوتر اشتغل فيها.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Live Speed Chart Card
        if (!controller.hasSpeedReading && controller.realLineStats != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'سرعة الخط من الراوتر',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _SpeedStatBox(
                          label: 'تحميل الخط',
                          value: controller.realLineStats!.syncDownMbps
                              .toStringAsFixed(1),
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SpeedStatBox(
                          label: 'رفع الخط',
                          value: controller.realLineStats!.syncUpMbps
                              .toStringAsFixed(1),
                          color: scheme.secondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${controller.devices.length} جهاز متصل دلوقتي حسب الراوتر. السرعة اللحظية هتظهر بعد تحديث تاني لو الراوتر بيطلع عدّادات.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          )
        else if (!controller.hasSpeedReading)
          const _NoReading(title: 'السرعة اللحظية', icon: Icons.speed_rounded)
        else
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'السرعة اللحظية',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${controller.activeDevices.length} أجهزة نشطة',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SpeedStatBox(
                        label: 'التحميل الآن',
                        value: controller.currentDownMbps.toStringAsFixed(1),
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SpeedStatBox(
                        label: 'الرفع الآن',
                        value: controller.currentUpMbps.toStringAsFixed(1),
                        color: scheme.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LiveSpeedChart(
                  download: controller.downHistory,
                  upload: controller.upHistory,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Quick Actions Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.65,
          children: [
            _QuickActionCard(
              title: 'واي فاي الضيوف',
              subtitle: controller.wifi.guestEnabled
                  ? 'شغالة: ${controller.wifi.guestSsid}'
                  : 'مقفولة على الراوتر',
              icon: Icons.people_outline_rounded,
              active: false,
              accent: MadarColors.success,
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('لسه ما اتنفذش: محتاج دعم الراوتر بتاعك'),
                ),
              ),
            ),
            _QuickActionCard(
              title: 'التوفير الليلي',
              subtitle: 'لسه مش متوصل بالراوتر',
              icon: Icons.bedtime_outlined,
              active: false,
              accent: MadarColors.warning,
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('لسه ما اتنفذش: محتاج دعم الراوتر بتاعك'),
                ),
              ),
            ),
            _QuickActionCard(
              title: 'دكتور الخط',
              subtitle: controller.hasLineReading
                  ? '${line.score}/100 • ${line.grade}'
                  : 'لسه مفيش قراءة',
              icon: Icons.monitor_heart_outlined,
              active: false,
              accent: !controller.hasLineReading
                  ? scheme.secondary
                  : line.severity == EventSeverity.error
                  ? MadarColors.error
                  : MadarColors.success,
              onTap: () => onNavigate(3, networkSubTab: 2),
            ),
            _QuickActionCard(
              title: 'مشاركة QR',
              subtitle: 'دخول فوري بدون باسورد',
              icon: Icons.qr_code_2_rounded,
              active: false,
              accent: scheme.secondary,
              onTap: () => _showQrSheet(context),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Members Snapshot
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text(
                      'استهلاك الأعضاء',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => onNavigate(1),
                      child: const Text('إدارة الحصص'),
                    ),
                  ],
                ),
                if (sortedMembers.isEmpty)
                  const Text('لسه مفيش أعضاء — ضيفهم من «إدارة الحصص».'),
                for (final m in sortedMembers.take(4)) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          m.paused ? '${m.name} (موقوف)' : m.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        controller.hasUsageReading
                            ? '${m.usedGB.toStringAsFixed(1)} / ${m.monthlyGB.toStringAsFixed(0)} GB'
                            : '— / ${m.monthlyGB.toStringAsFixed(0)} GB',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: controller.hasUsageReading
                          ? (m.percent / 100).clamp(0, 1)
                          : 0,
                      minHeight: 7,
                      backgroundColor: scheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        m.paused
                            ? Colors.grey
                            : m.percent >= 100
                            ? MadarColors.error
                            : m.percent >= 80
                            ? MadarColors.warning
                            : Color(m.colorValue),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Recent Events
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'آخر الأحداث',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 10),
                if (controller.events.isEmpty) const Text('—'),
                for (final ev in controller.events.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 5),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: switch (ev.severity) {
                              EventSeverity.error => MadarColors.error,
                              EventSeverity.warning => MadarColors.warning,
                              EventSeverity.success => MadarColors.success,
                              EventSeverity.info => scheme.secondary,
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ev.message,
                                style: const TextStyle(fontSize: 13),
                              ),
                              Text(
                                ev.timestamp,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: scheme.onSurface.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showQrSheet(BuildContext context) {
    if (!controller.wifi.guestEnabled && controller.wifi.pass24.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ضيف باسورد الواي فاي من شاشة الشبكة الأول'),
        ),
      );
      return;
    }
    final ssid = controller.wifi.guestEnabled
        ? controller.wifi.guestSsid
        : controller.wifi.ssid24;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                S(controller.language).encryptedQr,
                style: Theme.of(ctx).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(
                    controller.palette.cardRadius,
                  ),
                ),
                child: QrImageView(
                  data: MadarQrCrypto.encode(
                    ssid: ssid,
                    password: controller.wifi.guestEnabled
                        ? controller.wifi.guestPass
                        : controller.wifi.pass24,
                  ),
                  size: 190,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                ssid,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                S(controller.language).t(
                  'كاميرا عادية هتشوف نص مشفر بس، الباسورد مش بيظهر. يفتح بتطبيق مدَار فقط.',
                  'A normal camera sees only encrypted text; the password never shows.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GuestQrScreen(controller: controller),
                      ),
                    );
                  },
                  icon: const Icon(Icons.timer_outlined),
                  label: Text(S(controller.language).guestQr),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('تم'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoReading extends StatelessWidget {
  const _NoReading({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.6);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, size: 32, color: muted),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('لسه مفيش قراءة من الراوتر', style: TextStyle(color: muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeedStatBox extends StatelessWidget {
  const _SpeedStatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurface.withValues(alpha: 0.65)),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              const SizedBox(width: 4),
              Text('Mbps', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: active ? accent : scheme.outline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: accent),
                  const Spacer(),
                  if (active)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface.withValues(alpha: 0.65),
                      fontSize: 11.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
