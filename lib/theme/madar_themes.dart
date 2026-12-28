import 'package:material_ui/material_ui.dart';

/// One selectable app theme. The app icon and name never change with theme.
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

  bool get isDark => brightness == Brightness.dark;
}

class MadarPalettes {
  static const List<MadarPalette> all = [
    MadarPalette(
      id: 'sapphire', name: 'ياقوتي ليلي', brightness: Brightness.dark,
      background: Color(0xFF071426), card: Color(0xFF0D2138),
      cardAlt: Color(0xFF12304F), border: Color(0xFF1D4066),
      primary: Color(0xFF22C8F5), secondary: Color(0xFF2563EB),
      onSurface: Color(0xFFEAF4FF), muted: Color(0xFF8FB3D9),
    ),
    MadarPalette(
      id: 'arctic', name: 'أزرق قطبي', brightness: Brightness.light,
      background: Color(0xFFF2F6FC), card: Color(0xFFFFFFFF),
      cardAlt: Color(0xFFEDF3FB), border: Color(0xFFD9E5F2),
      primary: Color(0xFF2563EB), secondary: Color(0xFF06B6D4),
      onSurface: Color(0xFF0F2440), muted: Color(0xFF64748B),
    ),
    MadarPalette(
      id: 'violet', name: 'بنفسجي سديمي', brightness: Brightness.dark,
      background: Color(0xFF14101F), card: Color(0xFF1E1830),
      cardAlt: Color(0xFF2A2142), border: Color(0xFF3A2E5C),
      primary: Color(0xFF8B5CF6), secondary: Color(0xFFC084FC),
      onSurface: Color(0xFFF1EAFF), muted: Color(0xFFB9A6E3),
    ),
    MadarPalette(
      id: 'rose', name: 'وردي كوارتز', brightness: Brightness.light,
      background: Color(0xFFFBF4F6), card: Color(0xFFFFFFFF),
      cardAlt: Color(0xFFFBE9F0), border: Color(0xFFF3D3DE),
      primary: Color(0xFFE5487C), secondary: Color(0xFFF59E0B),
      onSurface: Color(0xFF3D1E2E), muted: Color(0xFF9A7386),
    ),
    MadarPalette(
      id: 'teal', name: 'فيروزي غامق', brightness: Brightness.dark,
      background: Color(0xFF062A2E), card: Color(0xFF0B3A40),
      cardAlt: Color(0xFF114C54), border: Color(0xFF175E68),
      primary: Color(0xFF2EE6A8), secondary: Color(0xFF22C8F5),
      onSurface: Color(0xFFE6FFFA), muted: Color(0xFF8FD8CC),
    ),
    MadarPalette(
      id: 'graphite', name: 'جرافيت كهرماني', brightness: Brightness.dark,
      background: Color(0xFF101114), card: Color(0xFF1A1B1F),
      cardAlt: Color(0xFF24262C), border: Color(0xFF33363F),
      primary: Color(0xFFF59E0B), secondary: Color(0xFFF97316),
      onSurface: Color(0xFFF5F1E8), muted: Color(0xFFB8B2A4),
    ),
    MadarPalette(
      id: 'sand', name: 'رمال دافية', brightness: Brightness.light,
      background: Color(0xFFFAF3EA), card: Color(0xFFFFFDF8),
      cardAlt: Color(0xFFF6EDE0), border: Color(0xFFEADBC6),
      primary: Color(0xFFD9552C), secondary: Color(0xFF5F7A5E),
      onSurface: Color(0xFF3A2A18), muted: Color(0xFF96805F),
    ),
    MadarPalette(
      id: 'emerald', name: 'زمردي احترافي', brightness: Brightness.dark,
      background: Color(0xFF071A12), card: Color(0xFF0E2A1D),
      cardAlt: Color(0xFF143A29), border: Color(0xFF1D5138),
      primary: Color(0xFF22C55E), secondary: Color(0xFF2EE6A8),
      onSurface: Color(0xFFE9FFF2), muted: Color(0xFF9AD8BE),
    ),
    MadarPalette(
      id: 'obsidian', name: 'أسود ذهبي', brightness: Brightness.dark,
      background: Color(0xFF0A0A0B), card: Color(0xFF141416),
      cardAlt: Color(0xFF1E1E20), border: Color(0xFF3A3220),
      primary: Color(0xFFE3B341), secondary: Color(0xFFF59E0B),
      onSurface: Color(0xFFFFF8E7), muted: Color(0xFFB8B2A4),
    ),
    MadarPalette(
      id: 'lime', name: 'ليموني سايبر', brightness: Brightness.dark,
      background: Color(0xFF0B1116), card: Color(0xFF121C24),
      cardAlt: Color(0xFF1A2833), border: Color(0xFF263746),
      primary: Color(0xFFA6E22E), secondary: Color(0xFF22C55E),
      onSurface: Color(0xFFF2FBEA), muted: Color(0xFF9FB3A8),
    ),
  ];

  static MadarPalette byId(String id) =>
      all.firstWhere((p) => p.id == id, orElse: () => all.first);
}
