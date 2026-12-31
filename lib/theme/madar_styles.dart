import 'package:material_ui/material_ui.dart';

/// One of the app's five glass styles.
///
/// A style owns the whole visual language, not just a hue: the coloured ground
/// the glass picks up, the three light blobs floating behind it, the ink the
/// text is set in, the accent family, and how thick and how blurred the glass
/// panels are.
class MadarStyle {
  const MadarStyle({
    required this.id,
    required this.name,
    required this.tagline,
    required this.brightness,
    required this.groundTop,
    required this.groundBottom,
    required this.blobOne,
    required this.blobTwo,
    required this.blobThree,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.accentDeep,
    required this.accentSoft,
    required this.positive,
    required this.warning,
    required this.danger,
    required this.glassAlpha,
    required this.glassBorder,
    required this.glassRadius,
    required this.blurSigma,
  });

  final String id;
  final String name;
  final String tagline;
  final Brightness brightness;

  /// Ground gradient, top to bottom.
  final Color groundTop;
  final Color groundBottom;

  /// The coloured lights behind the glass.
  final Color blobOne;
  final Color blobTwo;
  final Color blobThree;

  /// Text colour on the ground and on the glass.
  final Color ink;
  final Color muted;

  final Color accent;
  final Color accentDeep;
  final Color accentSoft;
  final Color positive;
  final Color warning;
  final Color danger;

  /// Glass panel fill and hairline, as alphas over [ink].
  final double glassAlpha;
  final double glassBorder;
  final double glassRadius;
  final double blurSigma;

  bool get isDark => brightness == Brightness.dark;
}

class MadarStyles {
  static const cobalt = MadarStyle(
    id: 'cobalt',
    name: 'ليل كوبالت',
    tagline: 'أزرق سماوي على أرضية كوبالت',
    brightness: Brightness.dark,
    groundTop: Color(0xFF101A3A),
    groundBottom: Color(0xFF05080F),
    blobOne: Color(0xFF2F6BFF),
    blobTwo: Color(0xFF00B4FF),
    blobThree: Color(0xFF6C4BFF),
    ink: Color(0xFFFFFFFF),
    muted: Color(0xFF9AA6C0),
    accent: Color(0xFF4CC2FF),
    accentDeep: Color(0xFF013A8C),
    accentSoft: Color(0xFF8AA8FF),
    positive: Color(0xFF5CE1B6),
    warning: Color(0xFFFFC46B),
    danger: Color(0xFFFF7A7A),
    glassAlpha: 0.08,
    glassBorder: 0.18,
    glassRadius: 24,
    blurSigma: 14,
  );

  static const orchid = MadarStyle(
    id: 'orchid',
    name: 'أوركيد',
    tagline: 'بنفسجي وردي ببلور حليبي',
    brightness: Brightness.dark,
    groundTop: Color(0xFF1B0A2A),
    groundBottom: Color(0xFF0B0413),
    blobOne: Color(0xFFD926F5),
    blobTwo: Color(0xFF7C3AED),
    blobThree: Color(0xFFF43F8E),
    ink: Color(0xFFFFFFFF),
    muted: Color(0xFFB6A6C8),
    accent: Color(0xFFF472D0),
    accentDeep: Color(0xFFA21CAF),
    accentSoft: Color(0xFFB388FF),
    positive: Color(0xFF9BF6D0),
    warning: Color(0xFFFFC46B),
    danger: Color(0xFFFF7A9A),
    glassAlpha: 0.12,
    glassBorder: 0.24,
    glassRadius: 26,
    blurSigma: 18,
  );

  static const emerald = MadarStyle(
    id: 'emerald',
    name: 'زمردي',
    tagline: 'أخضر زمردي عميق وبلور نضيف',
    brightness: Brightness.dark,
    groundTop: Color(0xFF04180F),
    groundBottom: Color(0xFF010805),
    blobOne: Color(0xFF0FD68F),
    blobTwo: Color(0xFF00C2B8),
    blobThree: Color(0xFF3B82F6),
    ink: Color(0xFFFFFFFF),
    muted: Color(0xFF93B3A6),
    accent: Color(0xFF34E0A8),
    accentDeep: Color(0xFF017A5C),
    accentSoft: Color(0xFF5BD8F0),
    positive: Color(0xFF9AF5C8),
    warning: Color(0xFFFFD166),
    danger: Color(0xFFFF8B8B),
    glassAlpha: 0.07,
    glassBorder: 0.15,
    glassRadius: 22,
    blurSigma: 13,
  );

  static const frost = MadarStyle(
    id: 'frost',
    name: 'ثلج فاتح',
    tagline: 'أرضية باستيل وبلور مدخّن',
    brightness: Brightness.light,
    groundTop: Color(0xFFEDF1FF),
    groundBottom: Color(0xFFDCE6FF),
    blobOne: Color(0xFF9DB4FF),
    blobTwo: Color(0xFF8FE8DC),
    blobThree: Color(0xFFF5B8E0),
    ink: Color(0xFF0C1424),
    muted: Color(0xFF5C6B85),
    accent: Color(0xFF0B84E8),
    accentDeep: Color(0xFF005FA8),
    accentSoft: Color(0xFF5B6BFF),
    positive: Color(0xFF0E9F6E),
    warning: Color(0xFFB45309),
    danger: Color(0xFFE23D5A),
    glassAlpha: 0.10,
    glassBorder: 0.14,
    glassRadius: 26,
    blurSigma: 16,
  );

  static const copper = MadarStyle(
    id: 'copper',
    name: 'نحاسي',
    tagline: 'دافي برتقالي نحاسي',
    brightness: Brightness.dark,
    groundTop: Color(0xFF1E0F08),
    groundBottom: Color(0xFF0A0503),
    blobOne: Color(0xFFF97316),
    blobTwo: Color(0xFFEF4444),
    blobThree: Color(0xFFF59E0B),
    ink: Color(0xFFFFF4EC),
    muted: Color(0xFFC0A392),
    accent: Color(0xFFFFA25B),
    accentDeep: Color(0xFFB45309),
    accentSoft: Color(0xFFFFD08A),
    positive: Color(0xFFFFD9A0),
    warning: Color(0xFFFFC46B),
    danger: Color(0xFFFF8A7A),
    glassAlpha: 0.10,
    glassBorder: 0.20,
    glassRadius: 24,
    blurSigma: 15,
  );

  static const List<MadarStyle> all = [cobalt, orchid, emerald, frost, copper];

  static const String fallbackId = 'cobalt';

  static MadarStyle byId(String? id) =>
      all.firstWhere((s) => s.id == id, orElse: () => cobalt);

  /// Any theme id saved by an older build maps onto the closest new style.
  static String migrate(String? id) {
    if (id == null || id.isEmpty) return fallbackId;
    final known = all.where((s) => s.id == id);
    if (known.isNotEmpty) return known.first.id;
    return switch (id) {
      'arctic' || 'rose' => 'frost',
      'sand' => 'copper',
      'emerald' || 'teal' || 'lime' => 'emerald',
      'violet' || 'aether' || 'neon' => 'orchid',
      _ => fallbackId,
    };
  }
}
