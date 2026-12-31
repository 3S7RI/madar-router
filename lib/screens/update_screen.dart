import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../services/updater.dart';
import '../state/madar_controller.dart';
import '../widgets/glass.dart';
import '../widgets/madar_lockup.dart';

/// The update, on its own screen: the download runs here with the real bytes
/// it has received, and when it is done Android's own installer takes over.
/// Nothing on this screen is an animation pretending to be progress.
class UpdateScreen extends StatefulWidget {
  const UpdateScreen({
    super.key,
    required this.controller,
    required this.update,
  });

  final MadarController controller;
  final MadarUpdate update;

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  int _got = 0;
  int _total = 0;
  String? _error;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _run();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _motion.dispose();
    super.dispose();
  }

  /// Coming back from the permission screen: if the file is already finished,
  /// hand it straight to the installer instead of downloading it again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _handOverIfReady();
  }

  Future<void> _handOverIfReady() async {
    if (_working) return;
    final file = await Updater.finishedApk(widget.update);
    if (file == null || !mounted) return;
    setState(() {
      _working = true;
      _error = null;
    });
    final problem = await Updater.handOver(widget.update, file);
    if (!mounted) return;
    setState(() {
      _working = false;
      _error = problem;
    });
    if (problem == null && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  /// Downloads with the bytes the network actually delivers, then hands the
  /// file to Android. A failure leaves a sentence and a retry, never a dead
  /// screen.
  Future<void> _run() async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final file = await Updater.downloadApk(widget.update, (got, total) {
        if (!mounted) return;
        setState(() {
          _got = got;
          _total = total;
        });
      });
      if (!mounted) return;
      if (file == null) {
        setState(() {
          _working = false;
          _error = 'التنزيل وقف قبل ما يخلص. جرّب تاني وهنكمل من المكان اللي وقفنا فيه.';
        });
        return;
      }
      final problem = await Updater.handOver(widget.update, file);
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = problem;
      });
      if (problem == null && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = 'حصلت مشكلة في التنزيل. جرّب تاني.';
      });
    }
  }

  static String _mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = S(c.language);
    final style = c.style;
    final total = _total > 0 ? _total : null;
    final progress = total != null ? (_got / total).clamp(0.0, 1.0) : null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassGround(
        style: style,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: MadarLockup(width: 170, color: style.ink)),
                    const SizedBox(height: 26),
                    Glass(
                      style: style,
                      radius: 26,
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: SizedBox(
                            width: 132,
                            height: 132,
                            child: AnimatedBuilder(
                              animation: _motion,
                              builder: (_, _) => Stack(
                                alignment: Alignment.center,
                                children: [
                                  CustomPaint(
                                size: const Size(132, 132),
                                painter: _UpdateRing(
                                  style: style,
                                  progress: progress,
                                  phase: _motion.value,
                                ),
                                  ),
                                  if (progress != null)
                                    Text(
                                      '${(progress * 100).round()}%',
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        color: style.ink,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            _error != null
                                ? s.t('التحديث وقف', 'The update stopped')
                                : s.t('بننزّل النسخة الجديدة', 'Downloading the new version'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: style.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error ??
                                (progress == null
                                    ? '${s.t('اتنزّل', 'Downloaded')} ${_mb(_got)} ${s.t('ميجا', 'MB')}'
                                    : '${_mb(_got)} ${s.t('من', 'of')} ${_mb(total!)} ${s.t('ميجا', 'MB')}'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: _error != null ? style.danger : style.muted,
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (_error != null)
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: style.accent,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _run,
                              child: Text(
                                s.t('جرّب تاني', 'Try again'),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          else
                            Text(
                              s.t(
                                'سيب الشاشة دي مفتوحة لحد ما يخلص',
                                'Keep this screen open until it finishes',
                              ),
                              style: TextStyle(fontSize: 12, color: style.muted),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.t(
                        'لما التنزيل يخلص، أندرويد هو اللي هيسألك لو تثبّت النسخة الجديدة.',
                        'When the download finishes, Android asks you whether to install it.',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, height: 1.5, color: style.muted),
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

/// The ring around the download: a real arc for the share that has arrived,
/// and a slow sweep around the circle while the size is still unknown.
class _UpdateRing extends CustomPainter {
  _UpdateRing({
    required this.style,
    required this.progress,
    required this.phase,
  });

  final dynamic style;
  final double? progress;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final centre = Offset(r, r);
    final stroke = size.width * 0.075;
    final rect = Rect.fromCircle(center: centre, radius: r - stroke / 2);

    canvas.drawCircle(
      centre,
      r - stroke / 2,
      Paint()
        ..color = style.ink.withValues(alpha: 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    final sweep = progress == null ? math.pi * 0.55 : progress! * math.pi * 2;
    final start = progress == null
        ? phase * math.pi * 2 - math.pi / 2
        : -math.pi / 2;
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: start,
          endAngle: start + math.pi * 2,
          colors: [style.accent, style.accentDeep, style.accent],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );

    // A soft dot travelling the ring, so it reads as working even before the
    // first byte lands.
    final angle = phase * math.pi * 2 - math.pi / 2;
    final dot = centre + Offset(math.cos(angle), math.sin(angle)) * (r - stroke / 2);
    canvas.drawCircle(
      dot,
      stroke * 0.34,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

  }

  @override
  bool shouldRepaint(covariant _UpdateRing old) =>
      old.phase != phase || old.progress != progress;
}
