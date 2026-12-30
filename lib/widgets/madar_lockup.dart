import 'package:material_ui/material_ui.dart';

/// The Madar wordmark, drawn from the two bundled fonts so it stays sharp at
/// any size: «مـــدار» in El Messiri with a kashida between the meem and the
/// dal, and MADAR in Outfit Light resting inside that gap.
///
/// [width] drives everything; the height follows from the mark's own shape.
class MadarLockup extends StatelessWidget {
  /// White ink, for dark grounds.
  const MadarLockup.dark({super.key, required this.width})
      : color = Colors.white;

  /// Deep navy ink, for light grounds.
  const MadarLockup.light({super.key, required this.width})
      : color = _navy;

  const MadarLockup({super.key, required this.width, required this.color});

  static const Color _navy = Color(0xFF0E1B33);

  /// Reference size the mark is measured at; everything scales from here.
  static const double _reference = 200;

  static const String _arabic = 'مــــــــدار';
  static const String _latin = 'MADAR';
  static const double _tracking = 26;

  final double width;
  final Color color;

  TextStyle get _arabicStyle => TextStyle(
        fontFamily: 'ElMessiri',
        fontSize: _reference,
        height: 1.15,
        fontWeight: FontWeight.w700,
        fontVariations: const [FontVariation('wght', 700)],
        color: color,
      );

  TextStyle get _latinStyle => TextStyle(
        fontFamily: 'Outfit',
        fontSize: 1,
        height: 1,
        fontWeight: FontWeight.w200,
        fontVariations: const [FontVariation('wght', 200)],
        letterSpacing: _tracking,
        color: color,
      );

  @override
  Widget build(BuildContext context) {
    final arStyle = _arabicStyle;
    final arabic = TextPainter(
      text: TextSpan(text: _arabic, style: arStyle),
      textDirection: TextDirection.rtl,
    )..layout();

    // The kashida run, so MADAR can sit centred inside it.
    final boxes = arabic.getBoxesForSelection(
      const TextSelection(baseOffset: 1, extentOffset: 9),
    );
    final kash = boxes.isEmpty
        ? Rect.fromLTWH(arabic.width * 0.4, arabic.height * 0.5,
            arabic.width * 0.3, 2)
        : boxes.map((b) => b.toRect()).reduce((a, b) => a.expandToInclude(b));

    final lines = arabic.computeLineMetrics();
    final baseline =
        lines.isEmpty ? arabic.height * 0.78 : lines.first.baseline;

    // MADAR is sized to three quarters of the gap, the setting Mohamed chose.
    final gapTarget = kash.width * 0.74;
    final probe = _latinPainter(100);
    final latinSize = 100 * gapTarget / probe.width;
    final latin = _latinPainter(latinSize);
    final latinStyle = _latinStyle.copyWith(fontSize: latinSize);

    final w = arabic.width + 8;
    final h = baseline + 108;
    final arLeft = (w - arabic.width) / 2;
    final latinLeft = (w - latin.width) / 2 + (kash.center.dx - arabic.width / 2);
    final latinTop = baseline - 22 - latin.height;

    return Semantics(
      label: 'مدَار',
      image: true,
      child: SizedBox(
        width: width,
        height: width * h / w,
        child: FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topLeft,
              children: [
                Positioned(
                  left: arLeft,
                  top: 0,
                  child: Text(
                    _arabic,
                    style: arStyle,
                    textDirection: TextDirection.rtl,
                  ),
                ),
                Positioned(
                  left: latinLeft,
                  top: latinTop,
                  child: Text(
                    _latin,
                    style: latinStyle,
                    textDirection: TextDirection.ltr,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextPainter _latinPainter(double size) => TextPainter(
        text: TextSpan(
          text: _latin,
          style: _latinStyle.copyWith(fontSize: size),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
}
