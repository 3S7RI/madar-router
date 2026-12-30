import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../state/madar_controller.dart';
import '../widgets/glass.dart';

/// Where someone who likes the app can support it.
///
/// The number lives here and nowhere else: changing it is one edit in this
/// file. The InstaPay handle is not decided yet, so its row says that rather
/// than showing a placeholder that looks real.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key, required this.controller});

  final MadarController controller;

  /// The one place the support number is written.
  static const etisalatCash = '01122161407';

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const _wallet = MethodChannel('madar/wallet');

  Future<void> _copy() async {
    await Clipboard.setData(
      const ClipboardData(text: SupportScreen.etisalatCash),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('الرقم اتنسخ')),
    );
  }

  Future<void> _openWallet() async {
    var opened = false;
    try {
      opened = await _wallet.invokeMethod<bool>('openEtisalatCash') ?? false;
    } catch (_) {
      opened = false;
    }
    if (opened || !mounted) return;
    await _copy();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('محفظة اتصالات كاش مش متسطّبة — الرقم اتنسخ، افتحها والصقه'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = S(c.language);
    final style = c.style;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(s.t('ادعم المطور', 'Support the developer')),
        backgroundColor: Colors.transparent,
      ),
      body: GlassGround(
        style: style,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Glass(
              style: style,
              radius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.favorite_rounded, color: style.accent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        s.t('مدار مجاني', 'Madar is free'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: style.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.t(
                      'لو التطبيق عجبك ووفّر عليك وقت، تقدر تدعم تطويره. الدعم بيروح لتطوير مدار نفسه: إصلاحات، ودعم راوترات أكتر، وتحديثات.',
                      'If the app helped you, you can support its development. Support goes into Madar itself: fixes, more routers, and updates.',
                    ),
                    style: TextStyle(fontSize: 13, height: 1.55, color: style.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Glass(
              style: style,
              radius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.account_balance_wallet_outlined,
                          size: 18, color: style.accent),
                      const SizedBox(width: 8),
                      Text(
                        s.t('اتصالات كاش', 'Etisalat Cash'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: style.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      color: style.ink.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            SupportScreen.etisalatCash,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 22,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w800,
                              color: style.ink,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _copy,
                          tooltip: s.t('انسخ الرقم', 'Copy the number'),
                          icon: Icon(Icons.copy_rounded, size: 19, color: style.accent),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _copy,
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: Text(s.t('انسخ الرقم', 'Copy number')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: style.accent,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _openWallet,
                          icon: const Icon(Icons.open_in_new_rounded, size: 17),
                          label: Text(
                            s.t('افتح المحفظة', 'Open the wallet'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.t(
                      'حوّل على الرقم ده من تطبيق اتصالات كاش. لو المحفظة مش متسطّبة، الرقم بيتنسخ وتفتحها إنت.',
                      'Send to this number from the Etisalat Cash app. If it is not installed, the number is copied and you open the app yourself.',
                    ),
                    style: TextStyle(fontSize: 11.5, height: 1.45, color: style.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Glass(
              style: style,
              radius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.account_balance_outlined,
                          size: 18, color: style.muted),
                      const SizedBox(width: 8),
                      Text(
                        s.t('إنستاباي', 'InstaPay'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: style.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.t(
                      'عنوان إنستاباي لسه بيتحدد، وهيتكتب هنا أول ما يتحدد.',
                      'The InstaPay handle is still being decided; it goes here once it is.',
                    ),
                    style: TextStyle(fontSize: 12, height: 1.45, color: style.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
