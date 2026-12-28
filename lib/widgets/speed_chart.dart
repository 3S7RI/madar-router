import 'dart:math';

import 'package:material_ui/material_ui.dart';

class BundleGauge extends StatelessWidget {
  const BundleGauge({
    super.key,
    required this.percent,
    required this.color,
    this.size = 108,
    this.strokeWidth = 9,
  });

  final int percent;
  final Color color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final trackColor = Theme.of(context).colorScheme.outline
        .withValues(alpha: 0.4);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GaugePainter(
          progress: (percent / 100).clamp(0.0, 1.0),
          color: color,
          trackColor: trackColor,
          strokeWidth: strokeWidth,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$percent%',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                'مستهلك',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    this.strokeWidth = 9,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = strokeWidth;
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawArc(rect, 0, pi * 2, false, trackPaint);

    final progPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, -pi / 2, pi * 2 * progress, false, progPaint);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}

class LiveSpeedChart extends StatelessWidget {
  const LiveSpeedChart({
    super.key,
    required this.download,
    required this.upload,
  });

  final List<double> download;
  final List<double> upload;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (download.length < 2 || download.every((v) => v <= 0)) {
      return const SizedBox(
        height: 100,
        child: Center(child: Text('لسه مفيش قراءة من الراوتر')),
      );
    }
    return SizedBox(
      height: 100,
      width: double.infinity,
      child: CustomPaint(
        painter: _SpeedChartPainter(
          download: download,
          upload: upload,
          downColor: scheme.primary,
          upColor: scheme.secondary,
          gridColor: scheme.outline.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class _SpeedChartPainter extends CustomPainter {
  const _SpeedChartPainter({
    required this.download,
    required this.upload,
    required this.downColor,
    required this.upColor,
    required this.gridColor,
  });

  final List<double> download;
  final List<double> upload;
  final Color downColor;
  final Color upColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (download.length < 2) return;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 1; i <= 2; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final maxVal = max(30.0, download.reduce(max)) * 1.1;
    _drawSeries(canvas, size, download, maxVal, downColor, fill: true);
    _drawSeries(canvas, size, upload, maxVal, upColor, fill: false);
  }

  void _drawSeries(
    Canvas canvas,
    Size size,
    List<double> values,
    double maxVal,
    Color color, {
    required bool fill,
  }) {
    const pad = 4.0;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = pad + (i / (values.length - 1)) * (size.width - pad * 2);
      final y =
          size.height - pad - (values[i] / maxVal) * (size.height - pad * 2);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    if (fill) {
      final fillPath = Path.from(path)
        ..lineTo(size.width - pad, size.height - pad)
        ..lineTo(pad, size.height - pad)
        ..close();
      canvas.drawPath(
        fillPath,
        Paint()
          ..style = PaintingStyle.fill
          ..color = color.withValues(alpha: 0.14),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeedChartPainter old) =>
      old.download != download ||
      old.upload != upload ||
      old.downColor != downColor;
}
