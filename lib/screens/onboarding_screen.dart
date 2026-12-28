import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../drivers/router_driver.dart';
import '../state/madar_controller.dart';
import '../widgets/madar_logo.dart';

/// First-launch gate: register your real network before the app shows
/// anything. No demo/fake data is displayed before this.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});
  final MadarController controller;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String _driverId = 'we';
  final _host = TextEditingController(text: '192.168.1.1');
  final _ssid = TextEditingController();
  final _wifiPass = TextEditingController();
  final _user = TextEditingController(text: 'admin');
  final _pass = TextEditingController();
  final _plan = TextEditingController(text: '200');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_host, _ssid, _wifiPass, _user, _pass, _plan]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit({bool saveAnyway = false}) async {
    if (_ssid.text.trim().isEmpty) {
      setState(
        () =>
            _error = S(widget.controller.language)
                .t('اكتب اسم شبكة الواي فاي', 'Enter your Wi-Fi name'),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await widget.controller.registerNetwork(
      newDriverId: _driverId,
      host: _host.text,
      username: _user.text,
      password: _pass.text,
      ssid: _ssid.text,
      wifiPassword: _wifiPass.text,
      plan: double.tryParse(_plan.text) ?? 200,
      saveAnyway: saveAnyway,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok && !saveAnyway) {
      setState(() => _error = r.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = S(c.language);
    final profiles = DriverRegistry.catalog
        .where((m) => m.id != 'simulator')
        .toList();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          children: [
            const Center(child: MadarLogo(size: 84, radius: 22)),
            const SizedBox(height: 16),
            Text(
              s.t('سجّل شبكتك أول مرة', 'Register your network'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              s.t(
                'مدَار مش هيعرض أي معلومات قبل ما تسجّل شبكتك الحقيقية. بياناتك بتتخزن على موبايلك بس.',
                'Madar shows nothing until you register your real network. Your data stays on your phone only.',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            DropdownButtonFormField<String>(
              initialValue: _driverId,
              decoration: InputDecoration(
                labelText: s.t('شركة / نوع الراوتر', 'ISP / router type'),
              ),
              items: [
                for (final m in profiles)
                  DropdownMenuItem(value: m.id, child: Text(m.name)),
              ],
              onChanged: (v) => setState(() => _driverId = v ?? 'we'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _host,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: s.t('عنوان الراوتر (IP)', 'Router IP'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ssid,
              decoration: InputDecoration(
                labelText: s.t('اسم شبكة الواي فاي', 'Wi-Fi name (SSID)'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _wifiPass,
              obscureText: true,
              decoration: InputDecoration(
                labelText: s.t('باسورد الواي فاي', 'Wi-Fi password'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _user,
              decoration: InputDecoration(
                labelText: s.t('اسم مستخدم الراوتر', 'Router admin username'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pass,
              obscureText: true,
              decoration: InputDecoration(
                labelText: s.t('باسورد الراوتر', 'Router admin password'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _plan,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: s.t('حجم الباقة الشهري GB', 'Monthly plan GB'),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  s.t(
                    'ملحوظة صادقة: تحديد جيجات كل شخص بدقة يحتاج OpenWrt أو MikroTik أو جهاز وسيط. راوترات الشركات العادية إمكانياتها محدودة (حظر وإعدادات أساسية).',
                    'Honest note: exact per-person quota needs OpenWrt, MikroTik, or an intermediary device. Standard ISP routers are limited.',
                  ),
                  style: const TextStyle(fontSize: 12.5, height: 1.5),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
              TextButton(
                onPressed: _busy ? null : () => _submit(saveAnyway: true),
                child: Text(
                  s.t(
                    'حفظ رغم فشل اختبار الاتصال',
                    'Save despite failed connection test',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _busy ? null : () => _submit(),
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.router_rounded),
              label: Text(
                s.t('اختبار الاتصال وحفظ الشبكة', 'Test connection & save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
