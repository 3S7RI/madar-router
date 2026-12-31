import 'package:material_ui/material_ui.dart';

/// The approved Madar wordmark, drawn from the artwork itself.
///
/// It is an image asset, not type set in code: the Arabic with its kashida and
/// MADAR inside the gap were approved as one drawing, and re-typesetting it at
/// small sizes broke it. [width] drives the size; the height follows the
/// artwork.
class MadarLockup extends StatelessWidget {
  /// White ink, for dark grounds.
  const MadarLockup.dark({super.key, required this.width})
      : _tint = null,
        _light = false;

  /// Deep navy ink, for light grounds.
  const MadarLockup.light({super.key, required this.width})
      : _tint = null,
        _light = true;

  /// White artwork, recoloured to [color].
  const MadarLockup({super.key, required this.width, required Color color})
      : _tint = color,
        _light = false;

  final double width;
  final Color? _tint;
  final bool _light;

  static const _white = 'assets/brand/wordmark_white.png';
  static const _navy = 'assets/brand/wordmark_navy.png';
  static const _aspect = 279 / 856;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      _light ? _navy : _white,
      width: width,
      height: width * _aspect,
      // Decoded at the size it is drawn instead of the full artwork size, and
      // sampled with a cheaper filter: it is a downscale either way.
      cacheWidth: (width * 3).round(),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      isAntiAlias: true,
    );
    return Semantics(
      label: 'مدَار',
      image: true,
      child: SizedBox(
        width: width,
        height: width * _aspect,
        child: _tint == null
            ? image
            : ColorFiltered(
                colorFilter: ColorFilter.mode(_tint, BlendMode.srcIn),
                child: image,
              ),
      ),
    );
  }
}
