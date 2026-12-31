import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/madar_styles.dart';

/// Numbers in this app read as "128" for big values and "6.5" for small ones.
String glassGb(double v) => v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// The coloured ground every glass panel picks up: a vertical gradient plus
/// three soft lights in the style's own colours.
class GlassGround extends StatelessWidget {
  const GlassGround({super.key, required this.style, required this.child});

  final MadarStyle style;
  final Widget child;

  Widget _blob(Color color, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: style.isDark ? 0.55 : 0.45),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [style.groundTop, style.groundBottom],
              ),
            ),
          ),
          Positioned(
            top: -120,
            right: -80,
            child: _blob(style.blobOne, 340),
          ),
          Positioned(
            top: 260,
            left: -120,
            child: _blob(style.blobTwo, 320),
          ),
          Positioned(
            bottom: -60,
            right: -60,
            child: _blob(style.blobThree, 300),
          ),
          child,
        ],
      );
}

/// One translucent panel: backdrop blur, the style's tint, and its hairline.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.style,
    required this.child,
    this.radius,
    this.padding = const EdgeInsets.all(16),
    this.alpha,
    this.tint,
  });

  final MadarStyle style;
  final Widget child;
  final double? radius;
  final EdgeInsets padding;
  final double? alpha;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final r = radius ?? style.glassRadius;
    return ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: style.blurSigma, sigmaY: style.blurSigma),
        child: RepaintBoundary(
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: tint ?? style.ink.withValues(alpha: alpha ?? style.glassAlpha),
              borderRadius: BorderRadius.circular(r),
              border: Border.all(
                color: style.ink.withValues(alpha: style.glassBorder),
                width: 0.8,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The plan, drawn as a glass sphere holding liquid up to [fraction] of its
/// height - the share that is left. The surface moves gently so it reads as
/// liquid, and only the orb repaints, never the card around it.
class LiquidOrb extends StatefulWidget {
  const LiquidOrb({
    super.key,
    required this.style,
    required this.fraction,
    required this.used,
    required this.plan,
    this.size = 120,
    this.showLabels = true,
    this.caption,
  });

  final MadarStyle style;
  final double fraction;
  final double used;
  final double plan;
  final double size;
  final bool showLabels;

  /// What the big number inside the ring is, shown above it.
  final String? caption;

  @override
  State<LiquidOrb> createState() => _LiquidOrbState();
}

class _LiquidOrbState extends State<LiquidOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waves = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  MadarStyle get style => widget.style;
  double get fraction => widget.fraction;
  double get used => widget.used;
  double get plan => widget.plan;
  double get size => widget.size;
  bool get showLabels => widget.showLabels;

  /// What the big number inside the ring is. Shown above it, so the figure is
  /// never read as something it is not.
  String? get caption => widget.caption;

  @override
  void dispose() {
    _waves.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: SizedBox(
        width: size,
        height: size,
        child: ClipOval(
          child: Builder(
            builder: (_) => Stack(
              alignment: Alignment.center,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        style.ink.withValues(alpha: style.isDark ? 0.30 : 0.17),
                        style.ink.withValues(alpha: style.isDark ? 0.13 : 0.07),
                      ],
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
                CustomPaint(
                  size: Size(size, size),
                  painter: _OrbPainter(style, fraction, _waves),
                ),
                if (showLabels)
                Transform.translate(
                  // Kept a little above the middle so the labels stay on the
                  // glass when the liquid is low, instead of straddling it.
                  offset: Offset(0, -size * 0.06),
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (caption != null)
                      Text(
                        caption!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: style.ink.withValues(alpha: 0.8),
                        ),
                      ),
                    Text(
                      glassGb(used),
                      style: TextStyle(
                        fontSize: size * 0.32,
                        fontWeight: FontWeight.w800,
                        height: 1,
                        color: style.ink,
                      ),
                    ),
                    Text(
                      'من ${glassGb(plan)} جيجا',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: style.ink.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: style.ink.withValues(alpha: 0.22),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ));
}

class _OrbPainter extends CustomPainter {
  /// Repaints come from the ticker itself, so a frame of water costs one paint
  /// and nothing else: no widget rebuild, no layout, no painter allocation.
  /// The ticker's value is read inside paint: a phase captured when the painter
  /// was built would freeze at the value it had on the last rebuild, and the
  /// surface would only move when the card happened to rebuild.
  _OrbPainter(this.style, this.fraction, this.waves) : super(repaint: waves);

  final MadarStyle style;
  final double fraction;
  final Animation<double> waves;

  /// 0 to 1 around the wave cycle, read fresh on every frame.
  double get phase => waves.value;

  /// The fill and the outline do not change from frame to frame, so they are
  /// built once per size instead of once per frame.
  Shader? _fill;
  Size? _fillSize;
  Paint? _stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final level = size.height * (1 - fraction.clamp(0.0, 1.0));
    final amp = (size.height * 0.032).clamp(3.0, 9.0);
    final t = phase * math.pi * 2;
    final wave = Path()..moveTo(0, level);
    for (var x = 0.0; x <= size.width; x += 2) {
      final u = x / size.width;
      // Three swells at different speeds, so the surface keeps changing shape
      // and never reads as a static curve.
      final y = level +
          math.sin(u * math.pi * 2 + t) * amp +
          math.sin(u * math.pi * 3 - t * 1.4) * amp * 0.55 +
          math.sin(u * math.pi * 5 + t * 0.8) * amp * 0.22;
      wave.lineTo(x, y);
    }
    wave
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    if (_fill == null || _fillSize != size) {
      _fillSize = size;
      _fill = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          style.accent.withValues(alpha: 0.80),
          style.accentDeep.withValues(alpha: 0.90),
        ],
      ).createShader(Offset.zero & size);
    }
    canvas.drawPath(wave, Paint()..shader = _fill);
    // A soft highlight travelling along the swell, so the surface catches
    // light as it moves. One more draw of the same path, nothing else.
    final shift = (phase * 2) % 1.0;
    canvas.drawPath(
      wave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-1 + shift * 2, 0),
          end: Alignment(1 + shift * 2, 0),
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.22),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      wave,
      _stroke ??= (Paint()
        ..color = style.ink.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) =>
      old.fraction != fraction || old.style != style;
}

/// Download and upload as two liquid columns with the real figures beside them.
class SpeedColumns extends StatelessWidget {
  const SpeedColumns({
    super.key,
    required this.style,
    required this.down,
    required this.up,
    this.max = 30,
    this.hasReading = true,
  });

  final MadarStyle style;
  final double down;
  final double up;
  final double max;
  final bool hasReading;

  @override
  Widget build(BuildContext context) {
    Widget column(String label, double value, Color color, IconData arrow) {
      final f = hasReading ? (value / max).clamp(0.03, 1.0) : 0.03;
      return Expanded(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(arrow, size: 13, color: color),
                      const SizedBox(width: 4),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: style.ink.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hasReading ? value.toStringAsFixed(1) : '—',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      color: style.ink,
                    ),
                  ),
                  Text(
                    'Mbps',
                    style: TextStyle(
                      fontSize: 10,
                      color: style.ink.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 16,
              height: 74,
              decoration: BoxDecoration(
                color: style.ink.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: style.ink.withValues(alpha: 0.16),
                  width: 0.8,
                ),
              ),
              // The column rises to a new figure instead of snapping to it, so
              // a reading that moves does not read as a glitch.
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: f, end: f),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    heightFactor: value,
                    child: Container(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        column('تحميل', down, style.accent, Icons.arrow_downward_rounded),
        Container(
          width: 0.8,
          height: 58,
          color: style.ink.withValues(alpha: 0.14),
          margin: const EdgeInsets.symmetric(horizontal: 14),
        ),
        column('رفع', up, style.accentSoft, Icons.arrow_upward_rounded),
      ],
    );
  }
}

/// The floating capsule bar: icons only, the active one in its own circle.
class GlassBar extends StatelessWidget {
  const GlassBar({
    super.key,
    required this.style,
    required this.items,
    required this.active,
    required this.onTap,
    this.badges = const {},
  });

  final MadarStyle style;
  final List<IconData> items;
  final int active;
  final ValueChanged<int> onTap;
  final Map<int, int> badges;

  @override
  Widget build(BuildContext context) {
    final dark = style.isDark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: dark ? 0.34 : 0.82),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.20),
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              // Every icon gets the same share of the bar, so nothing can
              // drift into its neighbour on a narrow phone.
              for (var i = 0; i < items.length; i++)
                Expanded(child: _item(i, items[i])),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, IconData icon) {
    final selected = i == active;
    final badge = badges[i] ?? 0;
    final glyph = Icon(
      icon,
      size: selected ? 21 : 22,
      color: selected ? Colors.white : Colors.white.withValues(alpha: 0.72),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(i),
        child: SizedBox(
          height: 64,
          child: Center(
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? Colors.white.withValues(alpha: 0.22) : null,
                shape: BoxShape.circle,
              ),
              child: badge > 0
                  ? Badge(
                      label: Text('$badge'),
                      backgroundColor: style.danger,
                      child: glyph,
                    )
                  : glyph,
            ),
          ),
        ),
      ),
    );
  }
}
