// Claude's animated splash (approved by Mohamed 2026-12-28): obsidian,
// white rounded-square blue house, orbit rings, «مدَار», 3 seconds.
// Images embedded as base64 — see madar_splash_assets.dart.
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'dart:convert';

import 'madar_splash_assets.dart';

class MadarSplash extends StatefulWidget {
  const MadarSplash({super.key, required this.onFinished});
  final VoidCallback onFinished;
  @override
  State<MadarSplash> createState() => _MadarSplashState();
}

class _MadarSplashState extends State<MadarSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 3));
  ui.Image? _house, _name;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<ui.Image> _load(String base64Png) async {
    final codec = await ui.instantiateImageCodec(base64Decode(base64Png));
    return (await codec.getNextFrame()).image;
  }

  Future<void> _start() async {
    final images = await Future.wait(
        [_load(madarHousePngBase64), _load(madarNamePngBase64)]);
    if (!mounted) return;
    setState(() {
      _house = images[0];
      _name = images[1];
    });
    _c.forward().whenComplete(() {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _house?.dispose();
    _name?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: Colors.black,
        child: _house == null
            ? const SizedBox.expand()
            : CustomPaint(
                size: Size.infinite,
                painter: _SplashPainter(_c, _house!, _name!),
              ),
      ),
    );
  }
}

class _Ring {
  const _Ring(this.a, this.b, this.tilt, this.turn, this.phase, this.travel);
  final double a, b, tilt, turn, phase, travel;
}

class _SplashPainter extends CustomPainter {
  _SplashPainter(this.anim, this.house, this.name) : super(repaint: anim);
  final Animation<double> anim;
  final ui.Image house, name;

  static const _sky = Color(0xFF38BDF8);
  static const _rings = [
    _Ring(100, 34, -22, 14, .20, .34),
    _Ring(120, 44, 18, -18, .55, -.26),
    _Ring(142, 56, -6, 10, .85, .20),
  ];

  // eased progress between two times in seconds
  double _p(double from, double to) => Curves.easeOutCubic.transform(
      ((anim.value * 3 - from) / (to - from)).clamp(0.0, 1.0));

  void _glow(Canvas canvas, Offset o, double r, Color color, double alpha) {
    // gaussian-like falloff
    final stops = List.generate(9, (i) => i / 8);
    final colors = [
      for (final s in stops)
        color.withValues(alpha: s == 1 ? 0 : alpha * math.exp(-math.pow(s * 2.5, 2)))
    ];
    canvas.drawCircle(o, r * 2.5,
        Paint()..shader = ui.Gradient.radial(o, r * 2.5, colors, stops));
  }

  @override
  void paint(Canvas canvas, Size size) {
    // design space is 360 x 640, centred on the real screen
    final s = math.min(size.width / 360, size.height / 640);
    const c = Offset(180, 320);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF070B16));
    canvas.save();
    canvas.translate(size.width / 2 - c.dx * s, size.height / 2 - c.dy * s);
    canvas.scale(s);

    final gl = _p(.1, 1.8);
    _glow(canvas, c, 115, const Color(0xFF1646B4), .42 * gl);
    _glow(canvas, c, 62, const Color(0xFF2563EB), .22 * gl);

    _paintRings(canvas, c);
    _paintLogo(canvas, c);

    // name: fades in and rises 12
    final r = _p(1.4, 2.2);
    const nw = 96.0;
    final nh = nw * name.height / name.width;
    const ny = 399.0;
    if (r > 0) {
      canvas.drawImageRect(
        name,
        Rect.fromLTWH(0, 0, name.width.toDouble(), name.height.toDouble()),
        Rect.fromLTWH(c.dx - nw / 2, ny + 12 * (1 - r), nw, nh),
        Paint()
          ..color = Colors.white.withValues(alpha: r)
          ..filterQuality = FilterQuality.high,
      );
    }

    // line grows from the centre
    final e = _p(1.8, 2.4);
    if (e > 0) {
      final half = 48 * e;
      final y = ny + nh + 16;
      final a = (e * 2).clamp(0.0, 1.0);
      canvas.drawRect(
        Rect.fromLTRB(c.dx - half, y - .5, c.dx + half, y + .5),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(c.dx - half, y),
            Offset(c.dx + half, y),
            [_sky.withValues(alpha: 0), _sky.withValues(alpha: a), _sky.withValues(alpha: 0)],
            [0, .5, 1],
          ),
      );
    }
    canvas.restore();

    // fade in from black
    final veil = 1 - _p(0, .4);
    if (veil > 0) {
      canvas.drawRect(
          Offset.zero & size, Paint()..color = Colors.black.withValues(alpha: veil));
    }
  }

  void _paintRings(Canvas canvas, Offset c) {
    final vis = _p(1.0, 1.6);
    if (vis == 0) return;
    final p = _p(1.0, 2.6);
    for (final g in _rings) {
      final th = (g.tilt + g.turn * p) * math.pi / 180;
      Offset at(double u) {
        final x = g.a * math.cos(u), y = g.b * math.sin(u);
        return c +
            Offset(x * math.cos(th) - y * math.sin(th),
                x * math.sin(th) + y * math.cos(th));
      }

      // nearer half is a bit brighter, which gives depth
      for (var i = 0; i < 180; i++) {
        final u = i * 2 * math.pi / 180;
        canvas.drawLine(
          at(u),
          at(u + 2 * math.pi / 180),
          Paint()
            ..strokeWidth = .7
            ..color = _sky.withValues(alpha: vis * (40 + 22 * math.sin(u)) / 255),
        );
      }

      // travelling dot with a short tail
      final u0 = (g.phase + g.travel * p) * 2 * math.pi;
      final dir = g.travel.sign;
      for (var j = 18; j > 0; j--) {
        canvas.drawCircle(at(u0 - dir * j * .028), 1.0 * (1 - j / 20),
            Paint()..color = _sky.withValues(alpha: vis * .43 * (1 - j / 18)));
      }
      final head = at(u0);
      _glow(canvas, head, 4, _sky, .5 * vis);
      canvas.drawCircle(head, 1.6,
          Paint()..color = const Color(0xFFC8ECFF).withValues(alpha: vis * .92));
    }
  }

  void _paintLogo(Canvas canvas, Offset c) {
    final q = _p(.3, 1.1);
    if (q == 0) return;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(.92 + .08 * q);
    final tile = RRect.fromRectAndRadius(
        Rect.fromCircle(center: Offset.zero, radius: 55),
        const Radius.circular(26));
    canvas.drawRRect(
      tile.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0xFF000410).withValues(alpha: .45 * q)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    // one layer so the tile and house fade together
    canvas.saveLayer(Rect.fromCircle(center: Offset.zero, radius: 56),
        Paint()..color = Colors.white.withValues(alpha: q));
    canvas.drawRRect(tile, Paint()..color = Colors.white);
    canvas.drawImageRect(
      house,
      Rect.fromLTWH(0, 0, house.width.toDouble(), house.height.toDouble()),
      Rect.fromCircle(center: Offset.zero, radius: 46),
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SplashPainter old) =>
      old.house != house || old.name != name;
}
