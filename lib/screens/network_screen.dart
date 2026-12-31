import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/qr_crypto.dart';
import '../core/dns_presets.dart';
import '../drivers/router_driver.dart';
import '../models/network_models.dart';
import '../state/madar_controller.dart';
import '../theme/madar_styles.dart';
import '../theme/madar_theme.dart';
import 'guest_qr_screen.dart';

class NetworkScreen extends StatefulWidget {
  const NetworkScreen({
    super.key,
    required this.controller,
    required this.subTab,
    required this.onSubTabChanged,
  });

  final MadarController controller;
  final int subTab;
  final ValueChanged<int> onSubTabChanged;

  @override
  State<NetworkScreen> createState() => _NetworkScreenState();
}

class _NetworkScreenState extends State<NetworkScreen> {
  bool _showPass24 = false;
  bool _showPass5 = false;

  late final TextEditingController _hostCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _passCtrl;
  late final TextEditingController _ssid24Ctrl;
  late final TextEditingController _pass24Ctrl;
  late final TextEditingController _ssid5Ctrl;
  late final TextEditingController _pass5Ctrl;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    _hostCtrl = TextEditingController(text: c.routerHost);
    _userCtrl = TextEditingController(text: c.routerUsername);
    _passCtrl = TextEditingController(text: c.routerPassword);
    _ssid24Ctrl = TextEditingController(text: c.wifi.ssid24);
    _pass24Ctrl = TextEditingController(text: c.wifi.pass24);
    _ssid5Ctrl = TextEditingController(text: c.wifi.ssid5);
    _pass5Ctrl = TextEditingController(text: c.wifi.pass5);
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _ssid24Ctrl.dispose();
    _pass24Ctrl.dispose();
    _ssid5Ctrl.dispose();
    _pass5Ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      'واي فاي و QR',
      'الـ DNS',
      'دكتور الخط',
      'الأتمتة',
      'الراوتر',
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                ChoiceChip(
                  label: Text(labels[i]),
                  selected: widget.subTab == i,
                  onSelected: (_) => widget.onSubTabChanged(i),
                ),
                if (i < labels.length - 1) const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        switch (widget.subTab) {
          0 => _buildWifiTab(context),
          1 => _buildDnsTab(context),
          2 => _buildDoctorTab(context),
          3 => _buildSchedulesTab(context),
          _ => _buildRouterTab(context),
        },
      ],
    );
  }

  Widget _buildWifiTab(BuildContext context) {
    final c = widget.controller;
    final w = c.wifi;
    final style = c.style;

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'شبكة 2.4 GHz (تغطية أوسع)',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'مناسبة للغرف البعيدة والتلفزيون',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    _RouterState(
                      style: style,
                      known: c.hasWifiReading,
                      on: w.enabled24,
                      onText: 'شغالة',
                      offText: 'مقفولة',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ssid24Ctrl,
                  onChanged: (v) => w.ssid24 = v,
                  decoration: const InputDecoration(
                    labelText: 'اسم الشبكة (SSID)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _pass24Ctrl,
                  obscureText: !_showPass24,
                  onChanged: (v) => w.pass24 = v,
                  decoration: InputDecoration(
                    labelText: 'كلمة المرور',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showPass24
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _showPass24 = !_showPass24),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      !c.hasWifiReading
                          ? Icons.help_outline_rounded
                          : w.hidden24
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                      size: 16,
                      color: style.muted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        !c.hasWifiReading
                            ? 'الراوتر ما قالش إذا كانت الشبكة مخفية عن البحث'
                            : w.hidden24
                                ? 'الشبكة مخفية عن البحث (مقروءة من الراوتر)'
                                : 'الشبكة ظاهرة في البحث (مقروءة من الراوتر)',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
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
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'شبكة 5 GHz (سرعة أعلى)',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'مناسبة للألعاب والبث القريب من الراوتر',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    _RouterState(
                      style: style,
                      known: false,
                      on: w.enabled5,
                      onText: 'شغالة',
                      offText: 'مقفولة',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ssid5Ctrl,
                  onChanged: (v) => w.ssid5 = v,
                  decoration: const InputDecoration(
                    labelText: 'اسم الشبكة (SSID)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _pass5Ctrl,
                  obscureText: !_showPass5,
                  onChanged: (v) => w.pass5 = v,
                  decoration: InputDecoration(
                    labelText: 'كلمة المرور',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showPass5
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () => setState(() => _showPass5 = !_showPass5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'أقصى عدد أجهزة مسموح بها',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${w.maxClients} جهاز',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: w.maxClients.clamp(4, 32).toDouble(),
                  min: 4,
                  max: 32,
                  divisions: 28,
                  onChanged: (v) {
                    w.maxClients = v.round();
                    setState(() {});
                  },
                ),
                const SizedBox(height: 4),
                Text(
                  'امسح الكود بكاميرا مدار وانت داخل تلقائي',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: QrImageView(
                    // What the router itself reports first, so the sharing
                    // code is real even when nothing was typed here.
                    data: MadarQrCrypto.encode(
                      ssid: w.guestEnabled
                          ? w.guestSsid
                          : (c.securityWifiSsid ?? w.ssid24),
                      password: w.guestEnabled
                          ? w.guestPass
                          : (c.securityWifiPass ?? w.pass24),
                    ),
                    size: 196,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  w.guestEnabled ? w.guestSsid : (c.securityWifiSsid ?? w.ssid24),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'كاميرا عادية هتشوف نص مشفر بس، الباسورد مش بيظهر. يفتح بتطبيق مدَار فقط.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GuestQrScreen(controller: c),
                          ),
                        ),
                        icon: const Icon(Icons.timer_outlined, size: 18),
                        label: const Text('كود الضيف المؤقت'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (c.wifiWritable)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        messenger.showSnackBar(const SnackBar(
                          content: Text('بنكتب الإعدادات في الراوتر...'),
                        ));
                        final err = await c.applyWifiToRouter();
                        messenger.showSnackBar(SnackBar(
                          content: Text(
                            err ?? 'الراوتر حفظ الإعدادات الجديدة وأكّدها.',
                          ),
                        ));
                      },
                      child: const Text('حفظ في الراوتر'),
                    ),
                  )
                else
                  Row(
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 16, color: style.muted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'الراوتر ده مش بيسمح لمدار يغيّر إعدادات الواي فاي، فالتعديل من صفحة الراوتر.',
                          style: TextStyle(fontSize: 11.5, color: style.muted),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDnsTab(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'أوضاع DNS والحماية الجاهزة',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'بدّل بين الحماية العائلية ومنع الإعلانات وأقل بينج بضغطة.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await c.pingAllDns();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          c.dnsPings.isEmpty
                              ? 'مفيش مزود DNS رد على القياس'
                              : 'اتقاس ${c.dnsPings.length} من ${kDnsPresets.length} مزود',
                        ),
                      ),
                    );
                  },
                  child: const Text('فحص البينج'),
                ),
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
                const Text(
                  'الـ DNS اللي الراوتر شغال بيه',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  c.routerDns == null
                      ? 'غير متاح — الراوتر مش بيقول إعدادات الـ DNS بتاعته.'
                      : c.routerDns!.join(' • '),
                  textDirection: c.routerDns == null
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 13,
                    color: c.routerDns == null
                        ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'مدار مش بيغيّر DNS الراوتر على الموديل ده. القايمة تحت للقياس والمقارنة، والتغيير من صفحة الراوتر.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final p in kDnsPresets) ...[
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(c.palette.cardRadius),
              side: BorderSide(
                color: c.activeDnsId == p.id ? scheme.primary : scheme.outline,
                width: c.activeDnsId == p.id ? 1.6 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(c.palette.cardRadius),
              // Nothing is switched on here: this model does not take a DNS
              // write from the app, and a tap that said "activated" was a lie.
              onTap: () {
                final ms = c.dnsPings[p.id];
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ms == null
                          ? '${p.name}: ${p.primary} — اعمل فحص البينج عشان تعرف سرعته.'
                          : '${p.name}: ${p.primary} — ${ms}ms. التغيير من صفحة الراوتر.',
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: c.activeDnsId == p.id
                                ? scheme.primary
                                : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            c.activeDnsId == p.id ? 'مفعّل' : p.badge,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: c.activeDnsId == p.id
                                  ? scheme.onPrimary
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${p.primary} • ${p.secondary}',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          c.dnsPings[p.id] == null
                              ? 'لسه ما اتقاسش'
                              : '${c.dnsPings[p.id]} ms',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: c.dnsPings[p.id] == null
                                ? MadarColors.warning
                                : MadarColors.success,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildDoctorTab(BuildContext context) {
    final c = widget.controller;
    if (!c.hasLineReading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('لسه مفيش قراءة من الراوتر')),
        ),
      );
    }
    final line = c.lineDiagnosis;
    if (line == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('الراوتر ما بعتش بيانات الخط الأرضي')),
        ),
      );
    }
    final color = switch (line.severity) {
      EventSeverity.error => MadarColors.error,
      EventSeverity.warning => MadarColors.warning,
      _ => MadarColors.success,
    };

    return Card(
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
                      const Text(
                        'تشخيص جودة الخط الأرضي',
                        style: TextStyle(fontSize: 12),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${line.score}',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: color,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '/ 100 • ${line.grade}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              line.summary,
              style: const TextStyle(fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.1,
              children: [
                _DoctorStatTile('SNR Down', '${line.stats.snrDown} dB'),
                _DoctorStatTile(
                  'Attenuation',
                  '${line.stats.attenuationDown} dB',
                ),
                _DoctorStatTile(
                  'أقصى سرعة للخط',
                  '${line.stats.maxDownMbps} Mbps',
                ),
                _DoctorStatTile('أخطاء CRC', '${line.stats.crcErrors}'),
              ],
            ),
            if (line.issues.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: MadarColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'مشاكل مكتشفة:',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: MadarColors.error,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final i in line.issues)
                      Text(
                        '• $i',
                        style: const TextStyle(fontSize: 12.5, height: 1.5),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Text(
              'توصيات دكتور الخط:',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            for (final t in line.tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $t',
                  style: const TextStyle(fontSize: 12.5, height: 1.5),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSchedulesTab(BuildContext context) {
    final c = widget.controller;
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الجداول الزمنية والأتمتة',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'افصل النت تلقائياً وقت النوم أو خفّض السرعة وقت المذاكرة.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openAddScheduleSheet(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('قاعدة'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final s in c.schedules) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${s.target} • ${s.days}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${s.timeRange} • ${s.actionLabel}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: s.enabled,
                    onChanged: (_) => c.toggleSchedule(s.id),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildRouterTab(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'الاتصال المباشر بالراوتر (بدون سيرفر خارجي)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                if (c.loginFailed) ...[
                  const SizedBox(height: 12),
                  Text(
                    c.routerError ??
                        'باسورد الراوتر غلط أو مختلف عن باسورد الواي فاي',
                    style: const TextStyle(color: Colors.red, fontSize: 12.5),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'باسورد صفحة إعدادات الراوتر (الأدمن)',
                      helperText: 'غالباً مكتوب على ضهر الراوتر، وممكن يختلف عن باسورد الواي فاي',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: c.isRefreshing
                          ? null
                          : () async {
                              final ok = await c.refreshRouterData(
                                newAdminPassword: _passCtrl.text,
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'تم تسجيل الدخول وقراءة الراوتر'
                                          : (c.routerError ??
                                                'لسه مش عارفين ندخل'),
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('جرّب تسجيل الدخول تاني'),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _hostCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عنوان الراوتر (IP)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _userCtrl,
                        decoration: const InputDecoration(
                          labelText: 'اسم المستخدم',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _passCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'كلمة السر',
                        ),
                      ),
                    ),
                  ],
                ),
                if (c.lastConnectionMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    c.lastConnectionMessage!,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: c.isConnecting
                        ? null
                        : () async {
                            final res = await c.connectRouter(
                              newDriverId: c.driverId,
                              host: _hostCtrl.text,
                              username: _userCtrl.text,
                              password: _passCtrl.text,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(res.message)),
                              );
                            }
                          },
                    icon: const Icon(Icons.link_rounded),
                    label: Text(
                      c.isConnecting
                          ? 'جاري الاتصال...'
                          : 'اختبار والاتصال بالراوتر',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final meta in DriverRegistry.catalog) ...[
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(c.palette.cardRadius),
              side: BorderSide(
                color: c.driverId == meta.id ? scheme.primary : scheme.outline,
                width: c.driverId == meta.id ? 1.6 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(c.palette.cardRadius),
              onTap: () async {
                _hostCtrl.text = meta.defaultHost;
                final res = await c.connectRouter(
                  newDriverId: meta.id,
                  host: meta.defaultHost,
                  username: _userCtrl.text,
                  password: _passCtrl.text,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(res.message)));
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            meta.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (c.driverId == meta.id)
                          Text(
                            'نشط',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meta.models.join(' • '),
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meta.quotaSummary,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: meta.isExactQuota
                            ? MadarColors.success
                            : MadarColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final json = c.exportBackupJson();
                  await Clipboard.setData(ClipboardData(text: json));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'تم نسخ النسخة الاحتياطية JSON إلى الحافظة',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.backup_outlined, size: 18),
                label: const Text('نسخة احتياطية'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: MadarColors.error,
                  side: const BorderSide(color: MadarColors.error),
                ),
                onPressed: () => _resetInTwoSteps(context, c),
                icon: const Icon(Icons.restore_rounded, size: 18),
                label: const Text('إعادة التعيين'),
              ),
            ),
          ],
        ),
      ],
    );
  }


  /// Wiping the app is two steps: what will go, then a last question. The
  /// first tap never commits anything.
  Future<void> _resetInTwoSteps(
    BuildContext context,
    MadarController c,
  ) async {
    final first = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة تعيين مدار'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('هيتم مسح الحاجات دي من الجهاز:'),
            SizedBox(height: 8),
            Text('• بيانات الراوتر والباقة'),
            Text('• الأجهزة والأسماء والحصص'),
            Text('• جدول الأتمتة وسجل الأحداث'),
            SizedBox(height: 10),
            Text('مش هيتم لمس أي حاجة على الراوتر نفسه.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('متابعة'),
          ),
        ],
      ),
    );
    if (first != true || !context.mounted) return;

    final second = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد أخير'),
        content: const Text(
          'مفيش رجوع بعد الخطوة دي. تحب نمسح كل حاجة ونرجع من الأول؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا، خلاص'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MadarColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('امسح كل حاجة'),
          ),
        ],
      ),
    );
    if (second != true) return;

    await c.resetAll();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تمت إعادة التعيين')),
    );
  }

  void _openAddScheduleSheet(BuildContext context) {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: 'عمر');
    final timeCtrl = TextEditingController(text: '23:00 – 07:00');
    var action = 'فصل الإنترنت';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'إضافة قاعدة أتمتة جديدة',
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'اسم القاعدة'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: targetCtrl,
                  decoration: const InputDecoration(labelText: 'العضو / الهدف'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: timeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'الفترة الزمنية',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: action,
                  decoration: const InputDecoration(labelText: 'الإجراء'),
                  items: const [
                    DropdownMenuItem(
                      value: 'فصل الإنترنت',
                      child: Text('فصل الإنترنت'),
                    ),
                    DropdownMenuItem(
                      value: 'تحديد السرعة 2 Mbps',
                      child: Text('تحديد السرعة 2 Mbps'),
                    ),
                    DropdownMenuItem(
                      value: 'تخفيض السرعة 50%',
                      child: Text('تخفيض السرعة 50%'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setSheetState(() => action = v);
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    final title = titleCtrl.text.trim();
                    if (title.isEmpty) return;
                    widget.controller.addSchedule(
                      title: title,
                      target: targetCtrl.text.trim(),
                      days: 'يومياً',
                      timeRange: timeCtrl.text.trim(),
                      actionLabel: action,
                    );
                    Navigator.pop(ctx);
                  },
                  child: const Text('إضافة القاعدة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DoctorStatTile extends StatelessWidget {
  const _DoctorStatTile(this.label, this.value);
  final String label;
  final String value;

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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: scheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

/// A Wi-Fi setting the app does not control. It shows what the router reports,
/// and says so plainly when the router does not report it at all.
class _RouterState extends StatelessWidget {
  const _RouterState({
    required this.style,
    required this.known,
    required this.on,
    required this.onText,
    required this.offText,
  });

  final MadarStyle style;
  final bool known;
  final bool on;
  final String onText;
  final String offText;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: style.ink.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          known ? (on ? onText : offText) : 'مش مقروء',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: known ? style.ink : style.muted,
          ),
        ),
      );
}
