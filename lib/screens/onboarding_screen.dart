import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../state/madar_controller.dart';
import '../theme/madar_styles.dart';
import '../widgets/glass.dart';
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
  final _weLine = TextEditingController();
  final _wePass = TextEditingController();
  bool _busy = false;
  bool _show = false;
  bool _showWe = false;
  String? _error;

  /// 0 = the router details, 1 = the WE package details. Setup is finished
  /// only after step 2, and neither step is filled in from saved credentials.
  int _step = 0;

  bool get _detailsReady =>
      _ssid.text.trim().isNotEmpty && _pass.text.isNotEmpty;

  bool get _weReady =>
      _weLine.text.trim().isNotEmpty && _wePass.text.isNotEmpty;

  @override
  void dispose() {
    _ssid.dispose();
    _pass.dispose();
    _weLine.dispose();
    _wePass.dispose();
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
    if (r.ok || saveAnyway) {
      await widget.controller.saveWeDetails(_weLine.text, _wePass.text);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!r.ok && !saveAnyway) _error = r.message;
    });
  }

  Widget _label(String text, MadarStyle style) => Padding(
        padding: const EdgeInsets.only(bottom: 6, right: 2),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: style.muted,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = S(c.language);
    final style = c.style;
    final radius = BorderRadius.circular(16);

    InputDecoration field(String hint, IconData icon) => InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontSize: 13.5, color: style.muted),
          filled: true,
          fillColor: style.isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.04),
          prefixIcon: Icon(icon, size: 19, color: style.muted),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          border: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: style.ink.withValues(alpha: 0.12)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: style.ink.withValues(alpha: 0.12)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: style.accent, width: 1.4),
          ),
        );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassGround(
      style: style,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: MadarLockup(
                      width: 200,
                      color: style.ink,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    s.t('أهلاً بيك في مدار', 'Welcome to Madar'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: style.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.t(
                      'خطوتين: بيانات الراوتر، وبعدها بيانات باقة WE',
                      'Two steps: the router details, then your WE package',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: style.muted,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Glass(
                    style: style,
                    radius: 24,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            _StepDot(
                              style: style,
                              n: '1',
                              done: _step > 0,
                              current: _step == 0,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                s.t(
                                  'بيانات الراوتر',
                                  'Router details',
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: style.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _StepDot(
                              style: style,
                              n: '2',
                              done: false,
                              current: _step == 1,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                s.t(
                                  'بيانات باقة WE',
                                  'WE package details',
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: style.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_step == 0) ...[
                        _label(s.t('اسم الشبكة', 'Network name'), style),
                        TextField(
                          controller: _ssid,
                          enabled: !_busy,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(fontSize: 14, color: style.ink),
                          decoration: field('WE_5G_1234', Icons.wifi_rounded),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.t(
                            'الاسم اللي بتشوفه في قايمة الواي فاي على الموبايل',
                            'The name you see in the Wi-Fi list on the phone',
                          ),
                          style: TextStyle(fontSize: 11.5, color: style.muted),
                        ),
                        const SizedBox(height: 14),
                        _label(s.t('باسورد الراوتر', 'Router password'), style),
                        TextField(
                          controller: _pass,
                          enabled: !_busy,
                          obscureText: !_show,
                          autocorrect: false,
                          enableSuggestions: false,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(fontSize: 14, color: style.ink),

                          decoration: field(
                            '••••••••',
                            Icons.lock_outline_rounded,
                          ).copyWith(
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _show = !_show),
                              icon: Icon(
                                _show
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 19,
                                color: style.muted,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.t(
                            'الباسورد اللي بيطلبه الراوتر وقت الدخول على إعداداته',
                            'The password the router asks for when you open its settings',
                          ),
                          style: TextStyle(fontSize: 11.5, color: style.muted),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: style.accent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _detailsReady
                              ? () => setState(() {
                                    _step = 1;
                                    _error = null;
                                  })
                              : null,
                          child: Text(
                            s.t('متابعة', 'Continue'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        ],
                        if (_step == 1) ...[
                        Text(
                          s.t(
                            'بيانات الباقة اللي بتقرأ منها: رقم الأرضي وباسورد حساب WE',
                            'Your package details: the landline number and the WE account password',
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: style.muted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _label(s.t('رقم الأرضي', 'Landline number'), style),
                        TextField(
                          controller: _weLine,
                          enabled: !_busy,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(fontSize: 14, color: style.ink),
                          decoration: field('0223456789', Icons.phone_outlined),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.t(
                            'الرقم اللي عليه الباقة',
                            'The number the package is on',
                          ),
                          style: TextStyle(fontSize: 11.5, color: style.muted),
                        ),
                        const SizedBox(height: 14),
                        _label(s.t('باسورد حساب WE', 'WE account password'), style),
                        TextField(
                          controller: _wePass,
                          enabled: !_busy,
                          obscureText: !_showWe,
                          autocorrect: false,
                          enableSuggestions: false,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(fontSize: 14, color: style.ink),
                          decoration:
                              field('••••••••', Icons.lock_outline_rounded)
                                  .copyWith(
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _showWe = !_showWe),
                              icon: Icon(
                                _showWe
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 19,
                                color: style.muted,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.t(
                            'بيتحفظ على جهازك عشان مدار يحدّث الباقة لوحده',
                            'Saved on your device so Madar can refresh the package itself',
                          ),
                          style: TextStyle(fontSize: 11.5, color: style.muted),
                        ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            decoration: BoxDecoration(
                              color: style.danger.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: style.danger.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  size: 17,
                                  color: style.danger,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      color: style.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed:
                                  _busy ? null : () => _submit(saveAnyway: true),
                              child: Text(
                                s.t('احفظ على أي حال', 'Save anyway'),
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ),
                        ],
                        if (_step == 1) ...[
                        const SizedBox(height: 18),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: style.accent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: (_busy || !_weReady) ? null : () => _submit(),
                          child: _busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  s.t('خلّص الإعداد', 'Finish setup'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 2),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                    _step = 0;
                                    _error = null;
                                  }),
                          child: Text(
                            s.t(
                              'رجوع لبيانات الراوتر',
                              'Back to the router details',
                            ),
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 14, color: style.muted),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          s.t(
                            'بياناتك بتفضل على جهازك، ومدار مش بيبعت حاجة لأي حد',
                            'Your details stay on your device; Madar sends them nowhere',
                          ),
                          style: TextStyle(fontSize: 11.5, color: style.muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// The little numbered circle next to each onboarding step.
class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.style,
    required this.n,
    required this.done,
    this.current = false,
  });
  final MadarStyle style;
  final String n;
  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) => Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: done
              ? style.accent.withValues(alpha: 0.18)
              : style.ink.withValues(alpha: 0.08),
          shape: BoxShape.circle,
          border: Border.all(
            color: done || current
                ? style.accent.withValues(alpha: current ? 0.9 : 0.5)
                : style.ink.withValues(alpha: 0.15),
            width: current ? 1.6 : 1,
          ),
        ),
        child: done
            ? Icon(Icons.check_rounded, size: 14, color: style.accent)
            : Text(
                n,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: style.muted,
                ),
              ),
      );
}
