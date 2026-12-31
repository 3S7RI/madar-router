import 'package:material_ui/material_ui.dart';

import '../core/dns_presets.dart';
import '../models/network_models.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';
import '../widgets/insight_widgets.dart';
import '../widgets/madar_logo.dart';
import '../widgets/theme_layouts.dart';

/// مركز الحماية: درجة حماية الشبكة، الدخلاء، المحظورين، DNS، واي فاي الضيف، وقوة الباسورد.
class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key, required this.controller});

  final MadarController controller;

  static int passwordScore(String pass) {
    if (pass.isEmpty) return 0;
    var s = 0;
    if (pass.length >= 8) s += 25;
    if (pass.length >= 12) s += 20;
    if (RegExp(r'[A-Z]').hasMatch(pass)) s += 15;
    if (RegExp(r'[0-9]').hasMatch(pass)) s += 20;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(pass)) s += 20;
    return s.clamp(0, 100);
  }

  int get _score {
    final c = controller;
    var score = 100;
    score -= c.intruders.length * 15;
    if (!c.intruderAlertsEnabled) score -= 10;
    // A password the router never reported is not a weak password: nothing is
    // taken off for what was never measured.
    final key = c.securityWifiPass;
    if (key != null) {
      final pass = passwordScore(key);
      if (pass < 50) {
        score -= 20;
      } else if (pass < 75) {
        score -= 10;
      }
    }
    if (c.wifi.guestEnabled && c.wifi.guestPass.length < 8) score -= 10;
    // Only a DNS setting the router actually reported can cost score. A value
    // the app cannot read is shown as unavailable, not counted against him.
    final dns = c.routerDns;
    if (dns != null && dns.isEmpty) score -= 8;
    return score.clamp(5, 100);
  }

  String get _grade {
    final s = _score;
    if (s >= 85) return 'ممتازة';
    if (s >= 70) return 'جيدة';
    if (s >= 50) return 'متوسطة';
    return 'ضعيفة';
  }

  Color get _gradeColor {
    final s = _score;
    if (s >= 85) return MadarColors.success;
    if (s >= 70) return controller.palette.primary;
    if (s >= 50) return MadarColors.warning;
    return MadarColors.error;
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('مركز الحماية')),
      body: ThemedBackground(
        palette: c.palette,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            _hero(context),
            const SizedBox(height: 12),
            _intruders(context),
            const SizedBox(height: 12),
            _blocked(context),
            const SizedBox(height: 12),
            _dns(context),
            const SizedBox(height: 12),
            _guestWifi(context),
            const SizedBox(height: 12),
            _password(context),
            const SizedBox(height: 12),
            _recommendations(context),
          ],
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    final c = controller;
    final p = c.palette;
    final color = _gradeColor;
    final score = _score;
    final summary = score >= 85
        ? 'شبكتك مقفولة كويس. كمّل كده وراجع الأجهزة الغريبة أول بأول.'
        : score >= 70
            ? 'الوضع كويس بس فيه كام حاجة تقدر تقفلها من التوصيات تحت.'
            : score >= 50
                ? 'فيه ثغرات واضحة في إعدادات الشبكة. ابدأ بالتوصيات تحت.'
                : 'الشبكة مكشوفة أكتر من اللازم. ننفّذ التوصيات حالًا.';
    return Card(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(p.cardRadius),
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [color.withValues(alpha: 0.18), p.card],
          ),
        ),
        child: Row(
          children: [
            ThemeGauge(
              layout: layoutOf(c.themeId),
              fraction: score / 100,
              color: color,
              track: p.cardAlt,
              size: 132,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$score',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  Text(
                    'من 100',
                    style: TextStyle(fontSize: 10.5, color: p.muted),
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
                    'درجة الحماية',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: p.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SoftPill(
                    label: _grade,
                    color: color,
                    icon: Icons.shield_rounded,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    summary,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.45,
                      color: p.muted,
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

  Widget _intruders(BuildContext context) {
    final c = controller;
    final p = c.palette;
    final list = c.intruders;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'أجهزة غريبة على الشبكة',
              accent: list.isEmpty ? MadarColors.success : MadarColors.error,
              trailing: SoftPill(
                label: '${list.length}',
                color: list.isEmpty ? MadarColors.success : MadarColors.error,
              ),
            ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user_rounded,
                        size: 18, color: MadarColors.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'مفيش أجهزة مجهولة متصلة دلوقتي. مدار بيراقب أي جهاز جديد.',
                        style: TextStyle(fontSize: 12, color: p.muted),
                      ),
                    ),
                  ],
                ),
              ),
            for (final d in list)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: MadarColors.error.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.person_search_rounded,
                          size: 18, color: MadarColors.error),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                          Text(
                            '${d.ip.isEmpty ? d.mac : d.ip} • ${d.vendor}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: MadarColors.error.withValues(alpha: 0.16),
                        foregroundColor: MadarColors.error,
                      ),
                      onPressed: () => _block(context, d),
                      child: const Text('حظر'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _blocked(BuildContext context) {
    final c = controller;
    final p = c.palette;
    final list = c.devices.where((d) => d.blocked).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'أجهزة محظورة',
              trailing: Text(
                '${list.length}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.muted,
                ),
              ),
            ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'مفيش أجهزة محظورة. تقدر تحظر أي جهاز من خريطة الشبكة أو صفحة الأجهزة.',
                  style: TextStyle(fontSize: 12, color: p.muted, height: 1.4),
                ),
              ),
            for (final d in list)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    const Icon(Icons.block_rounded,
                        size: 18, color: MadarColors.error),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        d.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12.5),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final err = await c.setDeviceBlocked(d.mac, false);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(err ?? 'تم فك الحظر عن ${d.name}'),
                          ),
                        );
                      },
                      child: const Text('فك الحظر'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dns(BuildContext context) {
    final c = controller;
    final p = c.palette;
    final active = kDnsPresets.firstWhere(
      (d) => d.id == c.activeDnsId,
      orElse: () => kDnsPresets.last,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'حماية DNS',
              trailing: SoftPill(
                label: active.badge,
                color: p.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              active.name,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(height: 3),
            Text(
              active.description,
              style: TextStyle(fontSize: 11.5, color: p.muted, height: 1.45),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 74,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kDnsPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final preset = kDnsPresets[i];
                  final selected = preset.id == c.activeDnsId;
                  final ping = c.dnsPings[preset.id];
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: selected
                        ? null
                        : () {
                            c.applyDns(preset.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('تم تفعيل ${preset.name}'),
                              ),
                            );
                          },
                    child: Container(
                      width: 150,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: selected
                            ? p.primary.withValues(alpha: 0.14)
                            : p.cardAlt,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? p.primary : p.border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.shield_outlined,
                                size: 14,
                                color: selected ? p.primary : p.muted,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  preset.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            ping == null ? preset.primary : '${ping}ms',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: p.muted,
                            ),
                          ),
                          Text(
                            preset.primary,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(fontSize: 9.5, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _guestWifi(BuildContext context) {
    final c = controller;
    final p = c.palette;
    return Card(
      child: SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        value: c.wifi.guestEnabled,
        onChanged: (_) => c.toggleGuestWifi(),
        secondary: Icon(
          Icons.wifi_tethering_rounded,
          color: c.wifi.guestEnabled ? p.primary : p.muted,
        ),
        title: const Text(
          'واي فاي الضيف',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        subtitle: Text(
          c.wifi.guestEnabled
              ? '${c.wifi.guestSsid} • ${c.guestActive ? "باسورد مؤقت شغال" : "الباسورد المؤقت انتهى"}'
              : 'مقفول — الضيوف بيدخلوا على شبكتك الأساسية',
          style: TextStyle(fontSize: 11.5, color: p.muted),
        ),
      ),
    );
  }

  Widget _password(BuildContext context) {
    final c = controller;
    final p = c.palette;
    // Straight from the router. Nothing here waits for a field on another
    // screen to be filled in.
    final key = c.securityWifiPass;
    final known = key != null;
    final score = known ? passwordScore(key) : 0;
    final color = !known
        ? p.muted
        : score >= 75
            ? MadarColors.success
            : score >= 50
                ? MadarColors.warning
                : MadarColors.error;
    final tips = <String>[
      if (known && key.length < 12) 'خلي الباسورد 12 حرف على الأقل',
      if (known && !RegExp(r'[A-Z]').hasMatch(key)) 'ضيف حرف كابيتال',
      if (known && !RegExp(r'[0-9]').hasMatch(key)) 'ضيف أرقام',
      if (known && !RegExp(r'[^A-Za-z0-9]').hasMatch(key)) 'ضيف رمز مثل @ أو #',
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'قوة باسورد الواي فاي',
              trailing: SoftPill(
                label: !known
                    ? 'مش مقروء'
                    : score >= 75
                        ? 'قوي'
                        : score >= 50
                            ? 'متوسط'
                            : 'ضعيف',
                color: color,
              ),
            ),
            const SizedBox(height: 6),
            MeterBar(fraction: score / 100, color: color, track: p.cardAlt, height: 10),
            const SizedBox(height: 10),
            if (!known)
              Row(
                children: [
                  Icon(Icons.help_outline_rounded, size: 16, color: p.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'الراوتر مش بيقول باسورد الواي فاي، فمفيش حاجة تتقاس. أول ما يقراه مدار من الراوتر هيتحسب هنا لوحده.',
                      style: TextStyle(fontSize: 11.5, height: 1.45, color: p.muted),
                    ),
                  ),
                ],
              )
            else if (tips.isEmpty)
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      size: 16, color: MadarColors.success),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'الباسورد الحالي مقفول كويس. غيّره كل 6 شهور.',
                      style: TextStyle(fontSize: 11.5, color: p.muted),
                    ),
                  ),
                ],
              )
            else
              for (final t in tips)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 5, color: p.muted),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          t,
                          style: TextStyle(fontSize: 11.5, color: p.muted),
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('غيّره من الشبكة ← الواي فاي، ومدار هيطبقه على الراوتر'),
                  ),
                ),
                icon: const Icon(Icons.password_rounded, size: 17),
                label: const Text('تغيير الباسورد'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recommendations(BuildContext context) {
    final c = controller;
    final p = c.palette;
    final items = <(IconData, String, Color)>[
      if (c.intruders.isNotEmpty)
        (
          Icons.person_search_rounded,
          'احظر ${c.intruders.length} جهاز غريب دلوقتي',
          MadarColors.error
        ),
      if (!c.intruderAlertsEnabled)
        (
          Icons.notifications_off_rounded,
          'شغّل تنبيه الدخلاء من الإعدادات',
          MadarColors.warning
        ),
      if (c.securityWifiPass != null && passwordScore(c.securityWifiPass!) < 75)
        (
          Icons.password_rounded,
          'قوّي باسورد الواي فاي (12 حرف + رمز)',
          MadarColors.warning
        ),
      if (c.routerDns == null)
        (
          Icons.help_outline_rounded,
          'الراوتر مش بيقول إعدادات الـ DNS، فمش قادرين نحسب الجزء ده',
          p.muted
        ),
      if (!c.wifi.guestEnabled)
        (
          Icons.wifi_tethering_rounded,
          'شغّل شبكة ضيف منفصلة بدل ما تدّي باسورد الشبكة الأساسية',
          p.primary
        ),
      if (c.devices.any((d) => d.limitMbps == 0 && d.online))
        (
          Icons.speed_rounded,
          'حدد حد سرعة للأجهزة اللي بتحمّل كتير',
          p.primary
        ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'توصيات سريعة',
              accent: items.isEmpty ? MadarColors.success : p.primary,
            ),
            if (items.isEmpty)
              Text(
                'مفيش حاجة ناقصة — إعداداتك في أحسن حال.',
                style: TextStyle(fontSize: 12, color: p.muted),
              ),
            for (final i in items)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: i.$3.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(i.$1, size: 15, color: i.$3),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        i.$2,
                        style: const TextStyle(fontSize: 12, height: 1.4),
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

  Future<void> _block(BuildContext context, NetworkDevice d) async {
    final err = await controller.setDeviceBlocked(d.mac, true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'تم حظر ${d.name}')),
    );
  }
}
