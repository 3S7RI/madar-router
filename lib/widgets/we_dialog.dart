import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';

/// Signs in to the user's My WE account. Returns 'manual' if the user would
/// rather type the numbers.
Future<String?> showWeDialog(BuildContext context, MadarController c) => showDialog<String>(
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

  @override
  void initState() {
    super.initState();
    _line.text = widget.controller.weLandline;
  }

  Future<void> _go() async {
    final c = widget.controller;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_captcha == null) {
        _captcha = await c.weStart(_line.text, _password.text);
        if (_captcha == null && mounted) Navigator.pop(context);
      } else {
        await c.weFinish(_code.text);
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      _error = '$e';
      _captcha = null;
      _code.clear();
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final q = c.weQuota;
    return AlertDialog(
      title: const Text('حساب My WE'),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'مدار بيجيب المستهلك والمتبقي من WE نفسها. الباسورد بيتبعت لموقع WE بس ومش بيتحفظ.',
                style: TextStyle(fontSize: 12.5),
              ),
              if (q != null) ...[
                const SizedBox(height: 8),
                Text('${q.offer}\nالمستهلك ${q.used.toStringAsFixed(2)} • المتبقي ${q.remain.toStringAsFixed(2)} جيجا',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
              if (_captcha == null) ...[
                TextField(
                  controller: _line,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقم الأرضي بكود المحافظة'),
                ),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'باسورد My WE'),
                ),
              ] else ...[
                const SizedBox(height: 12),
                Image.memory(_captcha!, height: 70, fit: BoxFit.contain),
                TextField(
                  controller: _code,
                  autofocus: true,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(labelText: 'اكتب اللي في الصورة'),
                  onSubmitted: (_) => _go(),
                ),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: const TextStyle(color: MadarColors.error)),
                ),
              if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
            ],
          ),
        ),
      ),
      actions: [
        if (q == null)
          TextButton(onPressed: () => Navigator.pop(context, 'manual'), child: const Text('إدخال يدوي'))
        else
          TextButton(
            onPressed: () {
              c.weLogout();
              Navigator.pop(context);
            },
            child: const Text('خروج من الحساب'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
        FilledButton(onPressed: _busy ? null : _go, child: Text(_captcha == null ? 'دخول' : 'تأكيد')),
      ],
    );
  }
}
