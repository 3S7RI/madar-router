import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../widgets/madar_logo.dart';

/// Intro #3 «أسود مضيء»: obsidian, blue glow, dotted network, logo, مدَار.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0B),
      body: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_c.value);
          return Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _NetPainter(t))),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.scale(
                      scale: 0.82 + 0.18 * t,
                      child: Opacity(
                        opacity: t,
                        child: const MadarLogo(size: 104, radius: 26),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Opacity(
                      opacity: ((_c.value - 0.25) / 0.5).clamp(0.0, 1.0),
                      child: const Text(
                        'مدَار',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 120,
                      child: LinearProgressIndicator(
                        value: _c.value,
                        color: const Color(0xFF22C8F5),
                        backgroundColor: Colors.white12,
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(
                bottom: 28,
                left: 0,
                right: 0,
                child: Text(
                  'الإصدار 1.0.0',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NetPainter extends CustomPainter {
  _NetPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF2563EB).withValues(alpha: 0.38 * t),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 260));
    canvas.drawCircle(center, 260, glow);
    final dot = Paint()..color = const Color(0xFF22C8F5).withValues(alpha: 0.5);
    final line = Paint()
      ..color = const Color(0xFF22C8F5).withValues(alpha: 0.18)
      ..strokeWidth = 1;
    final rng = Random(7);
    final pts = <Offset>[];
    for (var i = 0; i < 42; i++) {
      final p = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );
      pts.add(p);
      canvas.drawCircle(p, 1.8, dot);
    }
    for (var i = 0; i < pts.length - 1; i += 3) {
      canvas.drawLine(pts[i], pts[i + 1], line);
    }
    // orbit rings
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF22C8F5).withValues(alpha: 0.35);
    canvas.drawCircle(center, 92 + 10 * t, ring);
    canvas.drawCircle(
      center,
      132 + 16 * t,
      ring..color = const Color(0xFF22C8F5).withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _NetPainter old) => old.t != t;
}
