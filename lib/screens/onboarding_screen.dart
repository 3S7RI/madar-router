import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../state/madar_controller.dart';
import '../widgets/madar_lockup.dart';

/// First-launch gate: register your real network before the app shows
/// anything. No demo/fake data is displayed before this.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});
  final MadarController controller;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _ssid = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _show = false;
  String? _error;

  @override
  void dispose() {
    _ssid.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit({bool saveAnyway = false}) async {
    final s = S(widget.controller.language);
    if (_ssid.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(
        () => _error = s.t(
          'اكتب اسم الشبكة وباسورد الراوتر',
          'Enter the network name and router password',
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await widget.controller.registerNetwork(
      ssid: _ssid.text,
      password: _pass.text,
      saveAnyway: saveAnyway,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!r.ok && !saveAnyway) _error = r.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.controller.language);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: MadarLockup(
                  width: 240,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                s.t('سجّل شبكتك', 'Register your network'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                s.t(
                  'اتصل بواي فاي البيت، ومدار هيعرف نوع الراوتر لوحده',
                  'Join your home Wi-Fi and Madar will detect the router',
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _ssid,
                enabled: !_busy,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: s.t('اسم الشبكة', 'Network name'),
                  helperText: s.t(
                    'على ضهر الراوتر جنب SSID',
                    'Next to SSID on the router label',
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  prefixIcon: const Icon(Icons.wifi_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _pass,
                enabled: !_busy,
                obscureText: !_show,
                autocorrect: false,
                enableSuggestions: false,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: s.t('باسورد الراوتر', 'Router password'),
                  helperText: s.t(
                    'اللي جنب Password على ضهر الراوتر، مش WLAN Key',
                    'The one next to Password, not WLAN Key',
                  ),
                  helperMaxLines: 2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _show = !_show),
                    icon: Icon(
                      _show
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
                TextButton(
                  onPressed: _busy ? null : () => _submit(saveAnyway: true),
                  child: Text(s.t('احفظ على أي حال', 'Save anyway')),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _busy ? null : () => _submit(),
                child: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(s.t('متابعة', 'Continue')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
