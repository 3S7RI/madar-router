import 'package:material_ui/material_ui.dart';

import '../theme/madar_theme.dart';

/// Shown only when the authenticity check positively says this copy is not the
/// one we shipped. It is a dead end by design: nothing here can be used to
/// unlock the app, and nothing on the device is touched or deleted.
class LicenseBlockedScreen extends StatelessWidget {
  const LicenseBlockedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_outlined, size: 56, color: MadarColors.error),
              const SizedBox(height: 18),
              const Text(
                'نسخة غير أصلية',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                'التطبيق ده مش النسخة اللي اتنشرت من مدار. '
                'نزّل النسخة الأصلية من صفحة مدار وثبّتها، وكل بياناتك هتفضل زي ما هي.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, height: 1.6, color: MadarColors.darkBorder),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
