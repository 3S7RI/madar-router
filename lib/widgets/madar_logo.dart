import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/madar_themes.dart';

/// Fixed blue house + Wi-Fi logo in a white rounded square.
/// Never recolored by theme.
class MadarLogo extends StatelessWidget {
  const MadarLogo({super.key, this.size = 96, this.radius = 24});
  final double size;
  final double radius;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.35),
            blurRadius: 28,
            spreadRadius: 2,
          ),
        ],
      ),
      child: CustomPaint(painter: _HousePainter()),
    );
  }
}

class _HousePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final blue = Paint()
      ..color = const Color(0xFF0B5CFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roof = Path()
      ..moveTo(w * 0.24, h * 0.48)
      ..lineTo(w * 0.50, h * 0.24)
      ..lineTo(w * 0.76, h * 0.48);
    canvas.drawPath(roof, blue);
    // chimney
    canvas.drawLine(
      Offset(w * 0.66, h * 0.36),
      Offset(w * 0.66, h * 0.26),
      blue,
    );
    final walls = Path()
      ..moveTo(w * 0.32, h * 0.44)
      ..lineTo(w * 0.32, h * 0.74)
      ..lineTo(w * 0.44, h * 0.74)
      ..moveTo(w * 0.68, h * 0.44)
      ..lineTo(w * 0.68, h * 0.74)
      ..lineTo(w * 0.56, h * 0.74);
    canvas.drawPath(walls, blue);
    // Wi-Fi arcs
    final wifi = Paint()
      ..color = const Color(0xFF1D7BFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;
    for (final r in [0.085, 0.145, 0.205]) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(w * 0.5, h * 0.68), radius: w * r),
        pi * 1.18,
        pi * 0.64,
        false,
        wifi,
      );
    }
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.68),
      w * 0.035,
      Paint()..color = const Color(0xFF1D7BFF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Per-theme background shape language (pattern + gradient), painted behind UI.
class ThemedBackground extends StatelessWidget {
  const ThemedBackground({
    super.key,
    required this.palette,
    required this.child,
  });
  final MadarPalette palette;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: palette.gradient
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        palette.background,
                        Color.lerp(palette.background, palette.primary, 0.14)!,
                      ],
                    )
                  : null,
              color: palette.gradient ? null : palette.background,
            ),
          ),
        ),
        if (palette.pattern != MadarPattern.none)
          Positioned.fill(
            child: CustomPaint(
              painter: _PatternPainter(palette.pattern, palette.primary),
            ),
          ),
        child,
      ],
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter(this.pattern, this.color);
  final MadarPattern pattern;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color.withValues(alpha: 0.07);
    switch (pattern) {
      case MadarPattern.dots:
        for (double x = 14; x < size.width; x += 34) {
          for (double y = 14; y < size.height; y += 34) {
            canvas.drawCircle(Offset(x, y), 2.2, p);
          }
        }
      case MadarPattern.grid:
        p.strokeWidth = 1;
        for (double x = 0; x < size.width; x += 42) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
        }
        for (double y = 0; y < size.height; y += 42) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
        }
      case MadarPattern.diagonal:
        p.strokeWidth = 10;
        for (double i = -size.height; i < size.width; i += 64) {
          canvas.drawLine(
            Offset(i, size.height),
            Offset(i + size.height, 0),
            p,
          );
        }
      case MadarPattern.orbit:
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        final c = Offset(size.width * 0.85, size.height * 0.08);
        for (final r in [70.0, 120.0, 175.0, 235.0]) {
          canvas.drawCircle(c, r, p);
        }
        final c2 = Offset(size.width * 0.05, size.height * 0.92);
        for (final r in [60.0, 105.0, 155.0]) {
          canvas.drawCircle(c2, r, p);
        }
      case MadarPattern.none:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter old) =>
      old.pattern != pattern || old.color != color;
}
