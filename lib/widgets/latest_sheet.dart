import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../services/updater.dart';
import '../theme/madar_styles.dart';
import 'glass.dart';
import 'madar_logo.dart';

/// The state the Settings row opens when there is nothing newer to install.
/// It is a deliberate panel in the app's own language, not a toast: the
/// installed version, one plain sentence, and a quiet way to close it.
class LatestVersionSheet extends StatelessWidget {
  const LatestVersionSheet({
    super.key,
    required this.style,
    required this.strings,
    required this.onClose,
  });

  final MadarStyle style;
  final S strings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
      child: Glass(
        style: style,
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MadarLogo(size: 56, radius: 16),
            const SizedBox(height: 16),
            Text(
              s.t('أنت على أحدث إصدار من مدار',
                  'You are on the latest Madar'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: style.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${s.t('الإصدار', 'Version')} ${Updater.build}',
              style: TextStyle(
                fontSize: 13,
                color: style.ink.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.t('مفيش تحديث نازل دلوقتي. أول ما ينزل، هتلاقيه هنا.',
                  'Nothing newer is out right now. When it lands, it shows up here.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: style.ink.withValues(alpha: 0.62),
              ),
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: style.ink.withValues(alpha: 0.10)),
            TextButton(
              onPressed: onClose,
              style: TextButton.styleFrom(
                foregroundColor: style.accent,
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
              ),
              child: Text(
                s.t('تمام', 'Close'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
