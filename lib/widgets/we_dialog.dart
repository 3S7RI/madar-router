import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/plain_error.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';

/// Signs in to the user's My WE account and shows the package it reads.
/// Returns 'manual' if the user would rather type the numbers.
Future<String?> showWeDialog(BuildContext context, MadarController c) =>
    showDialog<String>(
      context: context,
      builder: (_) => _WeDialog(controller: c),
    );

class _WeDialog extends StatefulWidget {
  const _WeDialog({required this.controller});
  final MadarController controller;
  @override
  State<_WeDialog> createState() => _WeDialogState();
}

class _WeDialogState extends State<_WeDialog> {
  final _line = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  Uint8List? _captcha;
  String? _error;
  bool _busy = false;

  MadarController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _line.text = c.weLandline;
    _password.text = c.wePassword;
    _captcha = c.weNeedsCaptcha ? c.weCaptcha : null;
    _error = c.weError;
  }

  @override
  void dispose() {
    _line.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      _error = plainError(e);
      _captcha = null;
      _code.clear();
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error ??= c.weError;
    });
  }

  Future<void> _signIn() => _run(() async {
        if (_line.text.trim().isEmpty || _password.text.isEmpty) {
          throw 'اكتب رقم الأرضي وباسورد My WE.';
        }
        final captcha = await c.weStart(_line.text, _password.text);
        if (captcha != null && mounted) setState(() => _captcha = captcha);
        if (captcha == null && mounted) Navigator.pop(context);
      });

  Future<void> _confirmCode() => _run(() async {
        await c.weFinish(_code.text);
        if (mounted) Navigator.pop(context);
      });

  Future<void> _refresh() => _run(() async {
        await c.refreshWe();
        if (!mounted) return;
        if (c.weNeedsCaptcha) {
          setState(() => _captcha = c.weCaptcha);
        } else if (c.weError == null) {
          setState(() => _error = null);
        }
      });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final q = c.weQuota;
    final radius = BorderRadius.circular(16);

    InputDecoration field(String label, IconData icon) => InputDecoration(
          labelText: label,
          labelStyle: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.7)),
          prefixIcon: Icon(icon, size: 18, color: scheme.onSurface.withValues(alpha: 0.6)),
          filled: true,
          fillColor: scheme.onSurface.withValues(alpha: 0.04),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          border: OutlineInputBorder(borderRadius: radius),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: scheme.onSurface.withValues(alpha: 0.12)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: scheme.primary, width: 1.4),
          ),
        );

    Widget hint(String text) => Padding(
          padding: const EdgeInsets.only(top: 5, right: 2, left: 2),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: scheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        );

    final signedIn = q != null || c.weLandline.isNotEmpty && c.wePassword.isNotEmpty;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.sim_card_outlined, size: 19, color: scheme.primary),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'حساب My WE',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'مدار بيقرا الباقة من WE نفسها كل شوية لوحده، من غير ما تدخل حاجة تاني.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: scheme.onSurface.withValues(alpha: 0.72),
                ),
              ),
              if (q != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: scheme.onSurface.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        q.offer.isEmpty ? 'الباقة الحالية' : q.offer,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: q.total <= 0 ? 0 : (q.used / q.total).clamp(0, 1),
                          minHeight: 7,
                          backgroundColor: scheme.onSurface.withValues(alpha: 0.08),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _stat('المستهلك', '${q.used.toStringAsFixed(1)} جيجا', MadarColors.error),
                          const SizedBox(width: 14),
                          _stat('المتبقي', '${q.remain.toStringAsFixed(1)} جيجا', MadarColors.success),
                          if (q.daysLeft != null) ...[
                            const SizedBox(width: 14),
                            _stat('باقي', '${q.daysLeft} يوم', scheme.onSurface),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'آخر قراءة ${_ago(q.at)}',
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _refresh,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('تحديث الآن'),
                      ),
                    ),
                  ],
                ),
              ],
              if (_captcha != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.onSurface.withValues(alpha: 0.1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'WE طلبت كود من الصورة عشان تفتح الجلسة',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(_captcha!, height: 64, fit: BoxFit.contain),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _code,
                        autofocus: true,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(letterSpacing: 4, fontWeight: FontWeight.w700),
                        decoration: field('الكود اللي في الصورة', Icons.pin_outlined),
                        onSubmitted: (_) => _confirmCode(),
                      ),
                    ],
                  ),
                ),
              ] else if (!signedIn || c.weNeedsCaptcha) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _line,
                  enabled: !_busy,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 14),
                  decoration: field('رقم الأرضي بكود المحافظة', Icons.phone_outlined),
                ),
                hint('مثال: 0223456789، الرقم اللي عليه الباقة'),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: true,
                  style: const TextStyle(fontSize: 14),
                  decoration: field('باسورد My WE', Icons.lock_outline_rounded),
                  onSubmitted: (_) => _signIn(),
                ),
                hint('بيتحفظ على جهازك عشان مدار يحدّث لوحده بعد كده'),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: MadarColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: MadarColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 16, color: MadarColors.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: MadarColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(top: 14),
                  child: LinearProgressIndicator(minHeight: 3),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (q != null)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () {
                              c.weLogout();
                              Navigator.pop(context);
                            },
                      child: const Text('خروج من الحساب'),
                    )
                  else
                    TextButton(
                      onPressed: () => Navigator.pop(context, 'manual'),
                      child: const Text('إدخال يدوي'),
                    ),
                  const Spacer(),
                  if (_captcha != null)
                    FilledButton(
                      onPressed: _busy ? null : _confirmCode,
                      child: const Text('تأكيد'),
                    )
                  else if (!signedIn)
                    FilledButton(
                      onPressed: _busy ? null : _signIn,
                      child: const Text('دخول'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, String value, Color color) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
      );

  String _ago(DateTime at) {
    final d = DateTime.now().difference(at);
    if (d.inMinutes < 1) return 'دلوقتي';
    if (d.inMinutes < 60) return 'من ${d.inMinutes} دقيقة';
    if (d.inHours < 24) return 'من ${d.inHours} ساعة';
    return 'من ${d.inDays} يوم';
  }
}
