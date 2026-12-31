import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../screens/update_screen.dart';
import '../services/updater.dart';
import '../state/madar_controller.dart';

/// A strip that appears when a newer build is published: the version, a
/// download button, and a way to wave it away.
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({
    super.key,
    required this.controller,
    this.checkOnStart = true,
  });
  final MadarController controller;
  final bool checkOnStart;

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> with WidgetsBindingObserver {
  MadarUpdate? _update;
  String? _error;
  Timer? _timer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.checkOnStart) _check();
    // Builds land every few minutes, so a running app looks again on a short
    // cycle; a failed call waits for the next one instead of retrying.
    _timer = Timer.periodic(const Duration(minutes: 10), (_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (_checking) return;
    _checking = true;
    try {
      final u = await Updater.check();
      // Set it and clear it: a check that finds nothing newer takes the banner
      // off the screen instead of leaving the last one it saw up there.
      if (mounted && u?.code != _update?.code) setState(() => _update = u);
    } finally {
      _checking = false;
    }
  }

  Future<void> _dismiss() async {
    final u = _update;
    if (u != null) await Updater.skip(u.code);
    if (mounted) setState(() => _update = null);
  }

  @override
  Widget build(BuildContext context) {
    final u = _update;
    if (u == null) return const SizedBox.shrink();
    const double? p = null;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.30)),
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
                      const SizedBox(height: 2),
                      Text(
                        p == null
                            ? (_error ?? 'إصدار ${u.code} جاهز للتنزيل')
                            : 'مدار هيفتح المثبّت لما يخلص',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.35,
                          color: _error != null && p == null
                              ? scheme.error
                              : scheme.onSurface.withValues(alpha: 0.75),
                        ),
                      ),
                      if (p != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: p == 0 ? null : p,
                            minHeight: 4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (p == null) ...[
                  const SizedBox(width: 6),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(70, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => UpdateScreen(
                          controller: widget.controller,
                          update: u,
                        ),
                      ),
                    ),
                    child: const Text('تحديث', style: TextStyle(fontSize: 12.5)),
                  ),
                ],
                IconButton(
                  tooltip: 'بعدين',
                  visualDensity: VisualDensity.compact,
                  onPressed: _dismiss,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
