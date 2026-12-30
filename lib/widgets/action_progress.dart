import 'package:material_ui/material_ui.dart';

import '../core/plain_error.dart';

import '../theme/madar_theme.dart';

/// Shows a progress bar while [action] runs on the router, then an animated
/// green check, or the reason it failed. [action] returns null on success.
Future<bool> runWithProgress(
  BuildContext context, {
  required String working,
  required String done,
  required Future<String?> Function() action,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ActionDialog(working: working, done: done, action: action),
  );
  return ok ?? false;
}

class _ActionDialog extends StatefulWidget {
  const _ActionDialog({required this.working, required this.done, required this.action});
  final String working, done;
  final Future<String?> Function() action;

  @override
  State<_ActionDialog> createState() => _ActionDialogState();
}

class _ActionDialogState extends State<_ActionDialog> with TickerProviderStateMixin {
  // The router gives no percentage: the bar slows down as it goes and only
  // fills once the router has really confirmed.
  late final _bar = AnimationController(vsync: this, duration: const Duration(seconds: 30));
  late final _mark = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  bool _finished = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bar.animateTo(0.92, curve: Curves.easeOutCubic);
    _run();
  }

  Future<void> _run() async {
    String? error;
    try {
      error = await widget.action();
    } catch (e) {
      error = plainError(e);
    }
    if (!mounted) return;
    await _bar.animateTo(1, duration: const Duration(milliseconds: 350));
    if (!mounted) return;
    setState(() {
      _finished = true;
      _error = error;
    });
    await _mark.forward();
    if (error != null) return;
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _bar.dispose();
    _mark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final failed = _error != null;
    final color = failed ? MadarColors.error : MadarColors.success;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        content: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!_finished) ...[
                const Icon(Icons.router_rounded, size: 46),
                const SizedBox(height: 16),
                Text(widget.working, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                AnimatedBuilder(
                  animation: _bar,
                  builder: (context, _) => Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(value: _bar.value, minHeight: 10),
                      ),
                      const SizedBox(height: 8),
                      Text('${(_bar.value * 100).round()}%'),
                    ],
                  ),
                ),
              ] else ...[
                ScaleTransition(
                  scale: CurvedAnimation(parent: _mark, curve: Curves.elasticOut),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: color,
                    child: Icon(failed ? Icons.close_rounded : Icons.check_rounded,
                        size: 52, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _error ?? widget.done,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                if (failed) ...[
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('تمام'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
