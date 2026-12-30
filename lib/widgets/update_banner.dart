import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../services/updater.dart';

/// A strip that appears when a newer build is published.
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key});
  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  bool _show = false;
  double? _progress;
  String? _error;

  @override
  void initState() {
    super.initState();
    Updater.available().then((yes) {
      if (yes && mounted) setState(() => _show = true);
    });
  }

  Future<void> _update() async {
    setState(() {
      _progress = 0;
      _error = null;
    });
    try {
      await Updater.install((p) {
        if (mounted) setState(() => _progress = p);
      });
    } catch (e) {
      _error = '$e'.replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _progress = null);
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final p = _progress;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.28)),
            ),
            child: Row(
              children: [
                Icon(Icons.system_update_alt_rounded, size: 20, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        p == null
                            ? 'في تحديث جديد لمدَار'
                            : 'بنحمّل التحديث... ${(p * 100).round()}%',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      if (p != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(value: p == 0 ? null : p, minHeight: 4),
                        ),
                      ] else if (_error != null) ...[
                        const SizedBox(height: 4),
                        Text(_error!, style: const TextStyle(fontSize: 11.5)),
                      ],
                    ],
                  ),
                ),
                if (p == null) ...[
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(64, 34),
                    ),
                    onPressed: _update,
                    child: const Text('حدّث'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
