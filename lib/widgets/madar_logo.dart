import 'package:material_ui/material_ui.dart';

import '../theme/madar_styles.dart';
import '../theme/madar_themes.dart';
import 'glass.dart';

/// The Madar house mark, drawn from the approved artwork rather than redrawn.
/// It keeps its white rounded square so it reads the same on every ground and
/// is never recoloured by a theme.
class MadarLogo extends StatelessWidget {
  const MadarLogo({super.key, this.size = 96, this.radius = 24});
  final double size;
  final double radius;

  static const asset = 'assets/brand/house_icon.png';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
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
      child: Image.asset(
        asset,
        cacheWidth: 512,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        isAntiAlias: true,
      ),
    );
  }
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
