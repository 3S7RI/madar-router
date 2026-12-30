import 'package:material_ui/material_ui.dart';

enum MadarPattern { none, dots, grid, diagonal, orbit }

/// One selectable app theme: colors AND shapes. Icon/name never change.

class MadarPalette {
  const MadarPalette({
    required this.id,
    required this.name,
    required this.brightness,
    required this.background,
    required this.card,
    required this.cardAlt,
    required this.border,
    required this.primary,
    required this.secondary,
    required this.onSurface,
    required this.muted,
    this.cardRadius = 18,
    this.borderWidth = 1,
    this.buttonRadius = 14,
    this.gaugeWidth = 12,
    this.pattern = MadarPattern.none,
    this.gradient = false,
    this.shapeName = '',
  });

  final String id;
  final String name;
  final Brightness brightness;
  final Color background;
  final Color card;
  final Color cardAlt;
  final Color border;
  final Color primary;
  final Color secondary;
  final Color onSurface;
  final Color muted;
  // Shape language
  final double cardRadius;
  final double borderWidth;
  final double buttonRadius;
  final double gaugeWidth;
  final MadarPattern pattern;
  final bool gradient;
  final String shapeName;

  bool get isDark => brightness == Brightness.dark;
}

class MadarPalettes {
  static const List<MadarPalette> all = [
    MadarPalette(
      id: 'cobalt',
      name: 'ليل كوبالت',
      brightness: Brightness.dark,
      background: Color(0xFF05080F),
      card: Color(0xFF141B2E),
      cardAlt: Color(0xFF1A2338),
      border: Color(0x33FFFFFF),
      primary: Color(0xFF4CC2FF),
      secondary: Color(0xFF8AA8FF),
      onSurface: Color(0xFFFFFFFF),
      muted: Color(0xFF9AA6C0),
      cardRadius: 24,
      borderWidth: 0.8,
      buttonRadius: 16,
      gaugeWidth: 12,
      shapeName: 'بلور كوبالت',
    ),
    MadarPalette(
      id: 'orchid',
      name: 'أوركيد',
      brightness: Brightness.dark,
      background: Color(0xFF0B0413),
      card: Color(0xFF1F1230),
      cardAlt: Color(0xFF271741),
      border: Color(0x40FFFFFF),
      primary: Color(0xFFF472D0),
      secondary: Color(0xFFB388FF),
      onSurface: Color(0xFFFFFFFF),
      muted: Color(0xFFB6A6C8),
      cardRadius: 26,
      borderWidth: 0.8,
      buttonRadius: 18,
      gaugeWidth: 12,
      shapeName: 'بلور أوركيد',
    ),
    MadarPalette(
      id: 'emerald',
      name: 'زمردي',
      brightness: Brightness.dark,
      background: Color(0xFF010805),
      card: Color(0xFF0C1F16),
      cardAlt: Color(0xFF12291D),
      border: Color(0x2EFFFFFF),
      primary: Color(0xFF34E0A8),
      secondary: Color(0xFF5BD8F0),
      onSurface: Color(0xFFFFFFFF),
      muted: Color(0xFF93B3A6),
      cardRadius: 22,
      borderWidth: 0.8,
      buttonRadius: 16,
      gaugeWidth: 12,
      shapeName: 'بلور زمردي',
    ),
    MadarPalette(
      id: 'frost',
      name: 'ثلج فاتح',
      brightness: Brightness.light,
      background: Color(0xFFE8EEFF),
      card: Color(0xFFF7F9FF),
      cardAlt: Color(0xFFFFFFFF),
      border: Color(0xFFC9D4EE),
      primary: Color(0xFF0B84E8),
      secondary: Color(0xFF5B6BFF),
      onSurface: Color(0xFF0C1424),
      muted: Color(0xFF5C6B85),
      cardRadius: 26,
      borderWidth: 1,
      buttonRadius: 18,
      gaugeWidth: 12,
      shapeName: 'بلور ثلجي',
    ),
    MadarPalette(
      id: 'copper',
      name: 'نحاسي',
      brightness: Brightness.dark,
      background: Color(0xFF0A0503),
      card: Color(0xFF23130C),
      cardAlt: Color(0xFF2C1A10),
      border: Color(0x33FFFFFF),
      primary: Color(0xFFFFA25B),
      secondary: Color(0xFFFFD08A),
      onSurface: Color(0xFFFFF4EC),
      muted: Color(0xFFC0A392),
      cardRadius: 24,
      borderWidth: 0.8,
      buttonRadius: 16,
      gaugeWidth: 12,
      shapeName: 'بلور نحاسي',
    ),
  ];

  static MadarPalette byId(String id) =>
      all.firstWhere((p) => p.id == id, orElse: () => all.first);
}
