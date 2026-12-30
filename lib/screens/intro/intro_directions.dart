import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../widgets/madar_logo.dart';

/// The five 3-second intros, drawn as pure functions of a 0..1 progress so a
/// frame at any moment can be rendered without an animation clock.
enum IntroDirection { pulse, assembly, blobs, data, shine }

const _groundTop = Color(0xFF101A3A);
const _groundBottom = Color(0xFF05080F);
const _accent = Color(0xFF4CC2FF);
const _accentTwo = Color(0xFF8AA8FF);
const _brand = Color(0xFF0B5CFF);
const _violet = Color(0xFF6C4BFF);

double _seg(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0);

double _easeOut(double x) => 1 - math.pow(1 - x, 3).toDouble();

double _easeIn(double x) => math.pow(x, 3).toDouble();

double _easeInOut(double x) =>
    x < 0.5 ? 4 * x * x * x : 1 - math.pow(-2 * x + 2, 3) / 2;

double _back(double x) {
  const c1 = 1.70158;
  const c3 = c1 + 1;
  return 1 + c3 * math.pow(x - 1, 3) + c1 * math.pow(x - 1, 2);
}

class IntroFrame extends StatelessWidget {
  const IntroFrame({
    super.key,
    required this.direction,
    required this.t,
    this.font,
    this.weight = 800,
  });

  final IntroDirection direction;
  final double t;

  /// Wordmark family; null falls back to the app's own type.
  final String? font;
  final double weight;

  @override
  Widget build(BuildContext context) => switch (direction) {
        IntroDirection.pulse => _Pulse(t: t, font: font, weight: weight),
        IntroDirection.assembly => _Assembly(t: t, font: font, weight: weight),
        IntroDirection.blobs => _Blobs(t: t, font: font, weight: weight),
        IntroDirection.data => _Data(t: t, font: font, weight: weight),
        IntroDirection.shine => _Shine(t: t, font: font, weight: weight),
      };
}

// ── shared pieces ──────────────────────────────────────────────────

class _Ground extends StatelessWidget {
  const _Ground({required this.child, this.blobs = true});

  final Widget child;
  final bool blobs;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_groundTop, _groundBottom],
              ),
            ),
          ),
          if (blobs) ...[
            Positioned(
              top: -140,
              right: -100,
              child: _glow(_brand, 420, 0.50),
            ),
            Positioned(
              bottom: -120,
              left: -140,
              child: _glow(_violet, 380, 0.42),
            ),
            Positioned(
              top: 380,
              left: -80,
              child: _glow(const Color(0xFF00B4FF), 300, 0.30),
            ),
          ],
          child,
        ],
      );

  Widget _glow(Color color, double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
          ),
        ),
      );
}

class _Wordmark extends StatelessWidget {
  const _Wordmark({
    required this.t,
    this.from = 0.55,
    this.to = 0.85,
    this.spacing = 2,
    this.font,
    this.weight = 800,
  });

  final double t;
  final String? font;
  final double weight;
  final double from;
  final double to;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final p = _easeOut(_seg(t, from, to));
    return Opacity(
      opacity: p,
      child: Transform.translate(
        offset: Offset(0, 18 * (1 - p)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'مدَار',
              style: TextStyle(
                fontSize: 56,
                height: 1,
                fontFamily: font,
                fontWeight: FontWeight.w800,
                fontVariations: font == null
                    ? null
                    : [FontVariation('wght', weight)],
                color: Colors.white,
                letterSpacing: spacing,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'التحكم الذكي في راوتر البيت',
              style: TextStyle(
                fontSize: 13.5,
                fontFamily: font,
                fontVariations: font == null
                    ? null
                    : [FontVariation('wght', 400)],
                color: Colors.white.withValues(alpha: 0.68),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Underline extends StatelessWidget {
  const _Underline({required this.t, required this.width, this.from = 0.7});

  final double t;
  final double width;
  final double from;

  @override
  Widget build(BuildContext context) {
    final p = _easeInOut(_seg(t, from, from + 0.22));
    return Container(
      width: width * p,
      height: 3,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: const LinearGradient(colors: [_accent, _accentTwo]),
      ),
    );
  }
}

// ── ١ نبضة: rings rippling out of the logo ─────────────────────────

class _Pulse extends StatelessWidget {
  const _Pulse({required this.t, this.font, this.weight = 800});

  final double t;
  final String? font;
  final double weight;

  @override
  Widget build(BuildContext context) {
    final logoIn = _back(_seg(t, 0.06, 0.42));
    final logoFade = _seg(t, 0.06, 0.24);
    final rings = [0.16, 0.30, 0.44];
    return _Ground(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 260,
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final start in rings)
                  if (t > start)
                    Builder(builder: (context) {
                      final p = _seg(t, start, start + 0.55);
                      final size = 120 + 220 * _easeOut(p);
                      return Opacity(
                        opacity: (1 - p) * 0.55,
                        child: Container(
                          width: size,
                          height: size,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _accent.withValues(alpha: 0.9),
                              width: 1.6,
                            ),
                          ),
                        ),
                      );
                    }),
                Opacity(
                  opacity: logoFade,
                  child: Transform.scale(
                    scale: logoIn.clamp(0.0, 1.2),
                    child: const MadarLogo(size: 120, radius: 30),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          _Wordmark(t: t, font: font, weight: weight),
          const SizedBox(height: 18),
          _Underline(t: t, width: 96),
        ],
      ),
    );
  }
}

// ── ٢ تجميع: pieces fly together into the mark ─────────────────────

class _Assembly extends StatelessWidget {
  const _Assembly({required this.t, this.font, this.weight = 800});

  final double t;
  final String? font;
  final double weight;

  @override
  Widget build(BuildContext context) {
    final tile = _easeOut(_seg(t, 0.34, 0.56));
    final house = _easeOut(_seg(t, 0.10, 0.40));
    final wifi = _easeOut(_seg(t, 0.20, 0.50));
    // The pieces settle into the real brand mark for the last beat.
    final mark = _easeOut(_seg(t, 0.62, 0.80));
    return _Ground(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: tile,
                  child: Transform.scale(
                    scale: 0.6 + 0.4 * tile,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: _brand.withValues(alpha: 0.45),
                            blurRadius: 34,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, -18 - 40 * (1 - house)),
                  child: Opacity(
                    opacity: house * (1 - mark),
                    child: const Icon(
                      Icons.home_rounded,
                      size: 48,
                      color: _brand,
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, 28 + 42 * (1 - wifi)),
                  child: Opacity(
                    opacity: wifi * (1 - mark),
                    child: const Icon(
                      Icons.wifi_rounded,
                      size: 30,
                      color: Color(0xFF1D7BFF),
                    ),
                  ),
                ),
                Opacity(
                  opacity: mark,
                  child: Transform.scale(
                    scale: 0.94 + 0.06 * mark,
                    child: const MadarLogo(size: 120, radius: 30),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Wordmark(t: t, font: font, weight: weight, from: 0.5, to: 0.8),
          const SizedBox(height: 18),
          _Underline(t: t, width: 96, from: 0.66),
        ],
      ),
    );
  }
}

// ── ٣ بلور: coloured lights merge into one orb ─────────────────────

class _Blobs extends StatelessWidget {
  const _Blobs({required this.t, this.font, this.weight = 800});

  final double t;
  final String? font;
  final double weight;

  @override
  Widget build(BuildContext context) {
    final travel = _easeInOut(_seg(t, 0.06, 0.52));
    final merge = _seg(t, 0.46, 0.60);
    final pop = _back(_seg(t, 0.56, 0.78));
    final fade = 1 - _seg(t, 0.62, 0.78);

    Widget orb(Color color, Offset from, double size) => Transform.translate(
          offset: from * (1 - travel),
          child: Transform.scale(
            scale: 1 - 0.35 * merge,
            child: Opacity(
              opacity: fade * 0.9,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [color.withValues(alpha: 0.95), color.withValues(alpha: 0.05)],
                  ),
                ),
              ),
            ),
          ),
        );

    return _Ground(
      blobs: false,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                orb(_brand, const Offset(-150, -220), 240),
                orb(const Color(0xFF00B4FF), const Offset(170, -120), 210),
                orb(_violet, const Offset(-120, 230), 230),
                if (merge > 0 && merge < 1)
                  Opacity(
                    opacity: (1 - merge) * 0.55,
                    child: Container(
                      width: 220 + 260 * merge,
                      height: 220 + 260 * merge,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [Colors.white, Color(0x00FFFFFF)],
                        ),
                      ),
                    ),
                  ),
                Opacity(
                  opacity: pop.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 0.5 + 0.5 * pop,
                    child: const MadarLogo(size: 120, radius: 30),
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.42),
            child: _Wordmark(t: t, font: font, weight: weight, from: 0.6, to: 0.88),
          ),
          Align(
            alignment: const Alignment(0, 0.60),
            child: _Underline(t: t, width: 96, from: 0.76),
          ),
        ],
      ),
    );
  }
}

// ── ٤ بيانات: speed streaming up, then it settles into the mark ────

class _Data extends StatelessWidget {
  const _Data({required this.t, this.font, this.weight = 800});

  final double t;
  final String? font;
  final double weight;

  @override
  Widget build(BuildContext context) {
    final stream = _seg(t, 0.04, 0.62);
    final collapse = _easeIn(_seg(t, 0.52, 0.72));
    final logoIn = _back(_seg(t, 0.58, 0.80));
    final counter = _easeOut(_seg(t, 0.08, 0.55)) * 24.6;

    return _Ground(
      blobs: false,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _StreamPainter(stream, collapse)),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (t < 0.66)
                  Opacity(
                    opacity: (1 - _seg(t, 0.58, 0.66)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          counter.toStringAsFixed(1),
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontSize: 64,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Mbps',
                          style: TextStyle(
                            fontSize: 14,
                            letterSpacing: 3,
                            color: _accent.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                Opacity(
                  opacity: logoIn.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 0.7 + 0.3 * logoIn,
                    child: const MadarLogo(size: 120, radius: 30),
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.42),
            child: _Wordmark(t: t, font: font, weight: weight, from: 0.66, to: 0.9),
          ),
          Align(
            alignment: const Alignment(0, 0.60),
            child: _Underline(t: t, width: 96, from: 0.8),
          ),
        ],
      ),
    );
  }
}

class _StreamPainter extends CustomPainter {
  _StreamPainter(this.stream, this.collapse);

  final double stream;
  final double collapse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    for (var i = 0; i < 26; i++) {
      final seed = math.Random(i * 37);
      final x = seed.nextDouble() * size.width;
      final speed = 0.5 + seed.nextDouble();
      final phase = (stream * speed * 1.6 + seed.nextDouble()) % 1.0;
      final y = size.height * (1.1 - phase * 1.25);
      final start = Offset(x, y);
      final toward = Offset.lerp(start, center, collapse)!;
      final opacity = (0.12 + 0.55 * seed.nextDouble()) * (1 - collapse);
      paint.color = (i.isEven ? _accent : _accentTwo).withValues(alpha: opacity);
      canvas.drawLine(
        toward,
        toward.translate(0, -22 - seed.nextDouble() * 26),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StreamPainter old) =>
      old.stream != stream || old.collapse != collapse;
}

// ── ٥ سطوع: light sweeping across the mark ─────────────────────────

class _Shine extends StatelessWidget {
  const _Shine({required this.t, this.font, this.weight = 800});

  final double t;
  final String? font;
  final double weight;

  @override
  Widget build(BuildContext context) {
    final inScale = _back(_seg(t, 0.04, 0.34));
    final sweep = _easeInOut(_seg(t, 0.28, 0.62));
    final glow = _seg(t, 0.5, 0.95);
    return _Ground(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: 0.35 * glow,
                child: Container(
                  width: 190 + 60 * glow,
                  height: 190 + 60 * glow,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _accent.withValues(alpha: 0.5),
                        _accent.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Transform.scale(
                scale: inScale.clamp(0.0, 1.2),
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const MadarLogo(size: 120, radius: 30),
                        if (sweep > 0 && sweep < 1)
                          Positioned(
                            left: -120 + 340 * sweep,
                            top: -40,
                            child: Transform.rotate(
                              angle: 0.35,
                              child: Container(
                                width: 96,
                                height: 260,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0),
                                      Colors.white.withValues(alpha: 0.95),
                                      Colors.white.withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          _Wordmark(t: t, font: font, weight: weight, from: 0.42, to: 0.78, spacing: 2),
          const SizedBox(height: 18),
          _Underline(t: t, width: 96, from: 0.62),
        ],
      ),
    );
  }
}
