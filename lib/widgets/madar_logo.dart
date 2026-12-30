import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/madar_styles.dart';
import '../theme/madar_themes.dart';
import 'glass.dart';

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

/// The coloured ground every screen sits on, in the current style's colours.
class ThemedBackground extends StatelessWidget {
  const ThemedBackground({
    super.key,
    required this.palette,
    required this.child,
  });
  final MadarPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      GlassGround(style: MadarStyles.byId(palette.id), child: child);
}

