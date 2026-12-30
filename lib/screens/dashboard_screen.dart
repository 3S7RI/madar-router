import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_strings.dart';
import '../core/qr_crypto.dart';
import '../models/network_models.dart';
import 'guest_qr_screen.dart';
import 'network_map_screen.dart';
import 'security_screen.dart';
import '../state/madar_controller.dart';
import '../theme/madar_styles.dart';
import '../widgets/glass.dart';
import '../widgets/we_dialog.dart';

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
    final style = controller.style;
    final we = controller.weQuota;
    final f = controller.forecast;
    final plan = we?.total ?? controller.bundleGB;
    final used = we?.used ?? controller.bundleUsedGB;
    final remain = we?.remain ?? f.remainingGB;
    final fraction = plan > 0 ? (used / plan).clamp(0.0, 1.0) : 0.0;
    final percent = plan > 0 ? (fraction * 100).round() : 0;
    final daysLeft = we?.daysLeft ?? f.daysLeft;
    final safeDaily = daysLeft > 0 ? remain / daysLeft : f.safeDailyGB;

    final planCard = InkWell(
      onTap: () => _openBundle(context),
      borderRadius: BorderRadius.circular(style.glassRadius),
      child: Glass(
      style: style,
      padding: const EdgeInsets.fromLTRB(14, 16, 16, 16),
      child: Row(
        children: [
          LiquidOrb(
            style: style,
            fraction: fraction,
            used: used,
            plan: plan,
            size: 118,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$percent% مستخدم',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: style.ink.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 8),
                _kv(style, 'المتبقي', '${glassGb(remain)} جيجا', style.positive),
                _kv(style, 'يوميًا آمن', '${glassGb(safeDaily)} جيجا', style.ink),
                _kv(style, 'باقي', '$daysLeft يوم', style.ink),
              ],
            ),
          ),
        ],
      ),
      ),
    );

    final speedCard = Glass(
      style: style,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'السرعة الآن',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: style.ink,
                ),
              ),
              const Spacer(),
              Icon(Icons.bolt_rounded, size: 16, color: style.accent),
            ],
          ),
          const SizedBox(height: 12),
          SpeedColumns(
            style: style,
            down: controller.currentDownMbps,
            up: controller.currentUpMbps,
            hasReading: controller.hasSpeedReading,
          ),
        ],
      ),
    );

    final groupCard = Glass(
      style: style,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _link(
            style,
            icon: Icons.smartphone_rounded,
            color: style.accentSoft,
            label: 'الأجهزة',
            value: '${controller.activeDevices.length}',
            onTap: () => onNavigate(1),
          ),
          _divider(style),
          _link(
            style,
            icon: Icons.people_alt_rounded,
            color: style.positive,
            label: 'الأعضاء',
            value: '${controller.members.length}',
            onTap: () => onNavigate(1),
          ),
          _divider(style),
          _link(
            style,
            icon: Icons.shield_rounded,
            color: style.danger,
            label: 'الحماية',
            value: controller.intruders.isEmpty
                ? 'الشبكة مقفولة'
                : '${controller.intruders.length} جهاز غريب',
            onTap: () => _push(context, SecurityScreen(controller: controller)),
          ),
        ],
      ),
    );

    final devices = controller.activeDevices.take(3).toList();
    final devicesCard = Glass(
      style: style,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < devices.length; i++) ...[
            if (i > 0) _divider(style),
            _deviceRow(style, devices[i]),
          ],
          if (devices.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'مفيش أجهزة متصلة دلوقتي',
                style: TextStyle(fontSize: 13, color: style.muted),
              ),
            ),
        ],
      ),
    );

    final alert = controller.intruders.isEmpty
        ? null
        : Glass(
            style: style,
            tint: style.danger.withValues(alpha: 0.14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: style.danger, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'جهاز غريب متصل: ${controller.intruders.first.name}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: style.ink,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => onNavigate(1),
                  child: const Text('تفاصيل'),
                ),
              ],
            ),
          );

    return GlassGround(
      style: style,
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 700;
          final headerRow = Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الباقة',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: style.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _statusLine(),
                      style: TextStyle(fontSize: 12, color: style.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => _showQrSheet(context),
                borderRadius: BorderRadius.circular(22),
                child: Glass(
                style: style,
                radius: 22,
                padding: EdgeInsets.zero,
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(Icons.qr_code_2_rounded, size: 20, color: style.ink),
                ),
              ),
              ),
            ],
          );

          final quickRow = Row(
            children: [
              _quick(style, Icons.qr_code_2_rounded, 'مشاركة QR',
                  () => _showQrSheet(context)),
              const SizedBox(width: 10),
              _quick(style, Icons.monitor_heart_outlined, 'دكتور الخط',
                  () => onNavigate(2, networkSubTab: 2)),
              const SizedBox(width: 10),
              _quick(style, Icons.hub_rounded, 'خريطة الشبكة',
                  () => _push(context, NetworkMapScreen(controller: controller))),
              const SizedBox(width: 10),
              _quick(style, Icons.shield_outlined, 'مركز الحماية',
                  () => _push(context, SecurityScreen(controller: controller))),
            ],
          );

          final left = <Widget>[
            planCard,
            const SizedBox(height: 12),
            if (alert != null) ...[alert, const SizedBox(height: 12)],
            groupCard,
          ];
          final right = <Widget>[
            speedCard,
            const SizedBox(height: 12),
            devicesCard,
          ];

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 60, 16, 130),
            children: [
              headerRow,
              const SizedBox(height: 14),
              if (wide) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Column(children: left)),
                    const SizedBox(width: 14),
                    Expanded(child: Column(children: right)),
                  ],
                ),
                const SizedBox(height: 14),
                quickRow,
              ] else ...[
                planCard,
                const SizedBox(height: 12),
                speedCard,
                const SizedBox(height: 12),
                if (alert != null) ...[alert, const SizedBox(height: 12)],
                groupCard,
                const SizedBox(height: 12),
                devicesCard,
              ],
            ],
          );
        },
      ),
    );
  }

  String _statusLine() {
    if (controller.isRefreshing) return 'جاري القراءة من الراوتر...';
    if (controller.loginFailed) {
      return controller.routerError ?? 'تعذر قراءة الراوتر';
    }
    final at = controller.lastReadAt;
    if (at == null) return 'لسه ما قريناش من الراوتر';
    final hh = at.hour.toString().padLeft(2, '0');
    final mm = at.minute.toString().padLeft(2, '0');
    return 'آخر قراءة $hh:$mm • ${controller.activeDevices.length} جهاز متصل';
  }

  Widget _kv(MadarStyle style, String label, String value, Color valueColor) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 12, color: style.ink.withValues(alpha: 0.6)),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ],
        ),
      );

  Widget _quick(
    MadarStyle style,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) =>
      Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(style.glassRadius),
          child: Glass(
            style: style,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 18, color: style.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: style.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _divider(MadarStyle style) => Container(
        height: 0.6,
        color: style.ink.withValues(alpha: 0.14),
      );

  Widget _link(
    MadarStyle style, {
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: style.ink,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: style.ink.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_left_rounded,
                size: 20,
                color: style.ink.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      );

  Widget _deviceRow(MadarStyle style, NetworkDevice d) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(Icons.laptop_mac_rounded, size: 18, color: style.ink.withValues(alpha: 0.75)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                d.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: style.ink,
                ),
              ),
            ),
            Text(
              d.signal > 0 ? '${d.signal}%' : (d.ip.isEmpty ? d.mac : d.ip),
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 12, color: style.muted),
            ),
          ],
        ),
      );

  void _push(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _openBundle(BuildContext context) async {
    final choice = await showWeDialog(context, controller);
    if (choice == 'manual' && context.mounted) _editBundle(context);
  }

  void _editBundle(BuildContext context) {
    String text(double v) => v <= 0 ? '' : glassGb(v);
    final plan = TextEditingController(text: text(controller.bundleGB));
    final used = TextEditingController(text: text(controller.bundleUsedGB));
    final day = TextEditingController(text: '${controller.renewDay}');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('باقة الإنترنت'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: plan,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'سعة الباقة (جيجا)'),
              ),
              TextField(
                controller: used,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'المستهلك لحد دلوقتي (جيجا)',
                  helperText: 'هاته من تطبيق My WE، ومدار يكمل العد',
                  helperMaxLines: 2,
                ),
              ),
              TextField(
                controller: day,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'يوم التجديد في الشهر'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              controller.setBundle(
                double.tryParse(plan.text.trim()) ?? 0,
                double.tryParse(used.text.trim()) ?? 0,
                int.tryParse(day.text.trim()) ?? 1,
              );
              Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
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
