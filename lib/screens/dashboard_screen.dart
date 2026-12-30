import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_strings.dart';
import '../core/qr_crypto.dart';
import '../models/network_models.dart';
import 'guest_qr_screen.dart';
import 'network_map_screen.dart';
import 'security_screen.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';
import '../widgets/theme_layouts.dart';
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
    final layout = layoutOf(controller.themeId);
    final intruders = controller.intruders;
    final first = <Widget>[
      _usage(context, layout),
      const SizedBox(height: 12),
      _actions(context, layout),
    ];
    final second = <Widget>[
      _speed(context, layout),
      const SizedBox(height: 12),
      if (intruders.isNotEmpty) ...[
        _alert(context, intruders.first),
        const SizedBox(height: 12),
      ],
      _devices(context, layout),
    ];
    return LayoutBuilder(
      builder: (context, box) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _status(context),
          const SizedBox(height: 12),
          if (box.maxWidth >= 680)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Column(children: first)),
                const SizedBox(width: 16),
                Expanded(child: Column(children: second)),
              ],
            )
          else ...[
            _usage(context, layout),
            const SizedBox(height: 12),
            _speed(context, layout),
            const SizedBox(height: 12),
            _actions(context, layout),
            const SizedBox(height: 12),
            ...second.skip(2),
          ],
        ],
      ),
    );
  }

  Widget _status(BuildContext context) {
    final failed = controller.loginFailed;
    final at = controller.lastReadAt;
    final color = failed ? MadarColors.error : MadarColors.success;
    return Row(
      children: [
        Icon(Icons.circle, size: 9, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            controller.isRefreshing
                ? 'جاري القراءة من الراوتر...'
                : failed
                    ? (controller.routerError ?? 'تعذر قراءة الراوتر')
                    : at != null
                        ? 'آخر قراءة ${at.hour}:${at.minute.toString().padLeft(2, '0')} • ${controller.activeDevices.length} جهاز متصل'
                        : 'لسه ما قريناش من الراوتر، دوس تحديث فوق',
            style: TextStyle(fontSize: 12.5, color: _muted(context)),
          ),
        ),
      ],
    );
  }

  Color _muted(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65);

  static String _gb(double v) => v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  Widget _usage(BuildContext context, MadarLayout layout) {
    final p = controller.palette;
    final we = controller.weQuota;
    final plan = we?.total ?? controller.bundleGB;
    final used = we?.used ?? controller.bundleUsedGB;
    final left = we?.remain ?? (plan - used).clamp(0, plan);
    final fraction = plan > 0 ? used / plan : 0.0;
    final color = fraction >= 0.9
        ? MadarColors.error
        : fraction >= 0.75
            ? MadarColors.warning
            : p.primary;

    Widget number(String big, String small) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(big,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.1)),
            Text(small, style: TextStyle(fontSize: 11.5, color: _muted(context))),
          ],
        );
    ThemeGauge gauge(double size) => ThemeGauge(
          layout: layout,
          fraction: fraction,
          color: color,
          track: p.cardAlt,
          size: size,
          child: plan <= 0
              ? number(_gb(used), 'جيجا اتحسبت')
              : layout == MadarLayout.obsidian
                  ? number(_gb(left.toDouble()), 'جيجا متبقية')
                  : number('${_gb(used)} / ${_gb(plan)}', 'جيجابايت'),
        );
    final title = const Text('استهلاك الباقة الشهرية',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15));
    final String note;
    if (we != null) {
      final at = '${we.at.day}/${we.at.month} ${we.at.hour}:${we.at.minute.toString().padLeft(2, '0')}';
      note = 'المستهلك ${_gb(used)} • المتبقي ${_gb(left.toDouble())} جيجا'
          '${we.daysLeft == null ? '' : ' • باقي ${we.daysLeft} يوم'}\n'
          '${controller.weError ?? 'من WE • $at'}';
    } else if (plan <= 0) {
      note = 'دوس هنا واربط حساب WE';
    } else {
      note = 'المتبقي ${_gb(left.toDouble())} جيجا (تقريبي) • دوس واربط حساب WE';
    }
    final info = Text(note,
        style: TextStyle(fontSize: 12, color: we == null ? p.primary : _muted(context)));

    final body = switch (layout) {
      MadarLayout.sapphire || MadarLayout.arctic => Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, const SizedBox(height: 8), info],
              ),
            ),
            const SizedBox(width: 10),
            gauge(layout == MadarLayout.arctic ? 170 : 140),
          ],
        ),
      MadarLayout.sand => Column(
          children: [title, const SizedBox(height: 10), gauge(210), const SizedBox(height: 8), info],
        ),
      MadarLayout.obsidian => Center(
          child: Column(children: [gauge(180), const SizedBox(height: 10), title, info]),
        ),
      MadarLayout.lime => Column(
          children: [
            Align(alignment: AlignmentDirectional.centerStart, child: title),
            const SizedBox(height: 10),
            gauge(170),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < 20; i++)
                  Expanded(
                    child: Container(
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      color: i < (fraction * 20).round() ? color : p.cardAlt,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            info,
          ],
        ),
    };

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(p.cardRadius),
        onTap: () => _openBundle(context),
        child: Padding(padding: const EdgeInsets.all(18), child: body),
      ),
    );
  }

  Widget _speed(BuildContext context, MadarLayout layout) {
    final p = controller.palette;
    final has = controller.hasSpeedReading;
    final down = has ? controller.currentDownMbps.toStringAsFixed(1) : '—';
    final up = has ? controller.currentUpMbps.toStringAsFixed(1) : '—';
    const title = Text('السرعة المستخدمة دلوقتي',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5));
    Widget value(String arrow, String v, Color color, double size) => Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('$arrow ', style: TextStyle(color: color, fontSize: 14)),
            Text(v, style: TextStyle(fontSize: size, fontWeight: FontWeight.w800)),
            Text(' Mbps', style: TextStyle(fontSize: 11.5, color: _muted(context))),
          ],
        );
    final chart = ThemeSpeedChart(
      layout: layout,
      download: controller.downHistory,
      upload: controller.upHistory,
      color: p.primary,
      second: p.secondary,
      grid: p.border,
    );
    Widget box(String label, String arrow, String v, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.cardAlt,
              borderRadius: BorderRadius.circular(p.cardRadius / 2),
            ),
            child: Column(
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: color)),
                value(arrow, v, color, 22),
              ],
            ),
          ),
        );

    final head = switch (layout) {
      MadarLayout.lime => [
          title,
          const SizedBox(height: 10),
          Row(children: [
            box('تحميل', '↓', down, p.primary),
            const SizedBox(width: 8),
            box('رفع', '↑', up, p.secondary),
          ]),
        ],
      MadarLayout.obsidian => [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [title, value('↑', up, p.secondary, 15)],
          ),
          value('↓', down, p.primary, 34),
        ],
      MadarLayout.sand => [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [title, value('↓', down, p.primary, 15)],
          ),
          value('↑', up, p.secondary, 13),
        ],
      _ => [
          title,
          const SizedBox(height: 6),
          Wrap(spacing: 18, children: [
            value('↓', down, p.primary, layout == MadarLayout.arctic ? 26 : 20),
            value('↑', up, p.secondary, 18),
          ]),
        ],
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...head,
            const SizedBox(height: 10),
            if (controller.downHistory.length < 2)
              Text('بنقيس... الرسم هيظهر بعد كام ثانية',
                  style: TextStyle(fontSize: 12, color: _muted(context)))
            else
              chart,
          ],
        ),
      ),
    );
  }

  Widget _actions(BuildContext context, MadarLayout layout) {
    final p = controller.palette;
    final line = controller.lineDiagnosis;
    final items = [
      (
        Icons.devices_rounded,
        'الأجهزة المتصلة',
        '${controller.activeDevices.length} جهاز',
        () => onNavigate(1),
      ),
      (
        Icons.monitor_heart_outlined,
        'دكتور الخط',
        controller.hasLineReading ? '${line.score}/100 • ${line.grade}' : 'لسه مفيش قراءة',
        () => onNavigate(2, networkSubTab: 2),
      ),
      (Icons.qr_code_2_rounded, 'مشاركة QR', 'للضيوف', () => _showQrSheet(context)),
      (Icons.data_usage_rounded, 'الباقة', 'السعة والتجديد', () => _openBundle(context)),
      (
        Icons.hub_rounded,
        'خريطة الشبكة',
        '${controller.devices.length} جهاز',
        () => _push(context, NetworkMapScreen(controller: controller)),
      ),
      (
        Icons.shield_outlined,
        'مركز الحماية',
        controller.intruders.isEmpty ? 'الشبكة مقفولة' : '${controller.intruders.length} جهاز غريب',
        () => _push(context, SecurityScreen(controller: controller)),
      ),
    ];

    if (layout == MadarLayout.sand) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final i in items)
            ActionChip(
              avatar: Icon(i.$1, size: 18, color: p.primary),
              label: Text(i.$2),
              shape: const StadiumBorder(),
              onPressed: i.$4,
            ),
        ],
      );
    }
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: layout == MadarLayout.arctic ? 2.8 : 2.2,
      children: [
        for (final i in items)
          Card(
            margin: EdgeInsets.zero,
            child: InkWell(
              borderRadius: BorderRadius.circular(p.cardRadius),
              onTap: i.$4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(i.$1, color: p.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.$2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          if (layout != MadarLayout.arctic)
                            Text(i.$3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: _muted(context))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Widget _alert(BuildContext context, NetworkDevice d) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(controller.palette.cardRadius),
        side: const BorderSide(color: MadarColors.warning),
      ),
      child: ListTile(
        leading: const Icon(Icons.warning_amber_rounded, color: MadarColors.warning),
        title: const Text('جهاز غريب متصل',
            style: TextStyle(fontWeight: FontWeight.w700, color: MadarColors.warning)),
        subtitle: Text(d.name, overflow: TextOverflow.ellipsis),
        trailing: TextButton(
          onPressed: () => onNavigate(1),
          child: const Text('تفاصيل'),
        ),
      ),
    );
  }

  Widget _devices(BuildContext context, MadarLayout layout) {
    final p = controller.palette;
    final list = controller.activeDevices;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('أجهزة البيت',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const Spacer(),
                TextButton(onPressed: () => onNavigate(1), child: const Text('عرض الكل')),
              ],
            ),
            if (list.isEmpty)
              const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('—')),
            for (final d in list.take(5))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: p.cardAlt,
                  foregroundColor: p.primary,
                  child: const Icon(Icons.smartphone_rounded, size: 18),
                ),
                title: Text(d.name, overflow: TextOverflow.ellipsis),
                subtitle: Text(d.ip.isEmpty ? d.mac : d.ip),
                trailing: d.signal > 0 ? Text('${d.signal}%') : null,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBundle(BuildContext context) async {
    final choice = await showWeDialog(context, controller);
    if (choice == 'manual' && context.mounted) _editBundle(context);
  }

  void _editBundle(BuildContext context) {
    String text(double v) => v <= 0 ? '' : _gb(v);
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
