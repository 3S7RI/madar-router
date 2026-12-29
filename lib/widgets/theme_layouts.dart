import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// The five dashboard designs. Every colour theme belongs to one of them.
enum MadarLayout { sapphire, arctic, sand, obsidian, lime }

MadarLayout layoutOf(String themeId) => switch (themeId) {
      'arctic' || 'rose' => MadarLayout.arctic,
      'sand' => MadarLayout.sand,
      'obsidian' || 'graphite' => MadarLayout.obsidian,
      'lime' || 'emerald' || 'teal' => MadarLayout.lime,
      _ => MadarLayout.sapphire,
    };

/// Bundle gauge in the shape of the current design.
class ThemeGauge extends StatelessWidget {
  const ThemeGauge({
    super.key,
    required this.layout,
    required this.fraction,
    required this.color,
    required this.track,
    required this.size,
    this.child,
  });

  final MadarLayout layout;
  final double fraction;
  final Color color;
  final Color track;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final half = layout == MadarLayout.arctic || layout == MadarLayout.sand;
    return SizedBox(
      width: size,
      height: half ? size * 0.66 : size,
      child: CustomPaint(
        painter: _GaugePainter(layout, fraction.clamp(0, 1), color, track, size),
        child: Align(
          alignment: half ? Alignment.bottomCenter : Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.layout, this.fraction, this.color, this.track, this.size);
  final MadarLayout layout;
  final double fraction;
  final Color color;
  final Color track;
  final double size;

  @override
  void paint(Canvas canvas, Size box) {
    final center = Offset(box.width / 2, size / 2);
    final radius = size / 2 - size * 0.07;
    final rect = Rect.fromCircle(center: center, radius: radius);
    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    switch (layout) {
      case MadarLayout.arctic:
      case MadarLayout.sand:
        final width = size * 0.07;
        canvas.drawArc(rect, pi, pi, false, stroke(track, width));
        if (fraction > 0) {
          canvas.drawArc(rect, pi, pi * fraction, false, stroke(color, width));
        }
      case MadarLayout.sapphire:
        final width = size * 0.08;
        canvas.drawArc(rect, 0, 2 * pi, false, stroke(track, width));
        if (fraction > 0) {
          canvas.drawArc(rect, -pi / 2, 2 * pi * fraction, false, stroke(color, width));
        }
      case MadarLayout.obsidian:
        for (var i = 0; i < 60; i++) {
          final a = -pi / 2 + 2 * pi * i / 60;
          final dir = Offset(cos(a), sin(a));
          canvas.drawLine(center + dir * (radius - size * 0.09),
              center + dir * (radius - size * 0.055), stroke(track, 1.5));
        }
        canvas.drawArc(rect, 0, 2 * pi, false, stroke(track, size * 0.035));
        if (fraction > 0) {
          final glow = stroke(color.withValues(alpha: 0.55), size * 0.06)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
          canvas.drawArc(rect, -pi / 2, 2 * pi * fraction, false, glow);
          canvas.drawArc(rect, -pi / 2, 2 * pi * fraction, false, stroke(color, size * 0.035));
        }
      case MadarLayout.lime:
        const count = 48;
        for (var i = 0; i < count; i++) {
          final a = -pi / 2 + 2 * pi * i / count;
          final dir = Offset(cos(a), sin(a));
          final on = i < (fraction * count).round();
          final p = stroke(on ? color : track, size * 0.028)..strokeCap = StrokeCap.butt;
          canvas.drawLine(center + dir * (radius - size * 0.06), center + dir * radius, p);
        }
        canvas.drawArc(Rect.fromCircle(center: center, radius: radius + size * 0.035), 0,
            2 * pi, false, stroke(color.withValues(alpha: 0.5), 1.5));
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.fraction != fraction || old.color != color || old.layout != layout;
}

/// Live speed curve. Smooth with a soft fill, dotted for obsidian, sharp on a
/// grid for lime. Draws only measured samples.
class ThemeSpeedChart extends StatelessWidget {
  const ThemeSpeedChart({
    super.key,
    required this.layout,
    required this.download,
    required this.upload,
    required this.color,
    required this.second,
    required this.grid,
    this.height = 90,
  });

  final MadarLayout layout;
  final List<double> download;
  final List<double> upload;
  final Color color;
  final Color second;
  final Color grid;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _ChartPainter(this)),
      );
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.c);
  final ThemeSpeedChart c;

  @override
  void paint(Canvas canvas, Size size) {
    if (c.layout == MadarLayout.lime) {
      final line = Paint()..color = c.grid.withValues(alpha: 0.5);
      for (var x = 0.0; x <= size.width; x += 28) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      }
      for (var y = 0.0; y <= size.height; y += 22) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      }
    }
    final top = [...c.download, ...c.upload].fold<double>(1, max) * 1.15;
    void curve(List<double> data, Color color, bool fill) {
      if (data.length < 2) return;
      final step = size.width / (data.length - 1);
      final points = [
        for (var i = 0; i < data.length; i++)
          Offset(i * step, size.height - (data[i] / top) * (size.height - 6) - 3),
      ];
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      final sharp = c.layout == MadarLayout.lime || c.layout == MadarLayout.obsidian;
      for (var i = 1; i < points.length; i++) {
        final a = points[i - 1], b = points[i];
        if (sharp) {
          path.lineTo(b.dx, b.dy);
        } else {
          final mid = (a.dx + b.dx) / 2;
          path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
        }
      }
      if (fill) {
        final area = Path.from(path)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(
          area,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
            ).createShader(Offset.zero & size),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      if (c.layout == MadarLayout.obsidian) {
        for (var i = 0; i < points.length; i += 3) {
          canvas.drawCircle(points[i], 3, Paint()..color = color);
        }
      }
    }

    curve(c.download, c.color, true);
    curve(c.upload, c.second, false);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => true;
}
