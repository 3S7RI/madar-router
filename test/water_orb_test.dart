import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madar_app/theme/madar_styles.dart';
import 'package:madar_app/widgets/glass.dart';
import 'package:material_ui/material_ui.dart';

/// The water in the package orb is drawn by a painter that repaints from its
/// own ticker. A phase captured when the painter was built froze the surface:
/// it only moved when the card around it happened to rebuild, which read as a
/// slideshow. This test paints the orb twice, a few frames apart, and fails if
/// the two frames are identical.
void main() {
  testWidgets('the water moves on its own between frames', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: LiquidOrb(
              style: MadarStyles.cobalt,
              fraction: 0.6,
              used: 60,
              plan: 100,
              size: 160,
            ),
          ),
        ),
      ),
    );
    // Let the first frame settle, then take a picture.
    await tester.pump(const Duration(milliseconds: 100));
    final first = await _pixels(tester, key);
    // A quarter of the three-second wave cycle later.
    await tester.pump(const Duration(milliseconds: 700));
    final second = await _pixels(tester, key);

    expect(first, isNotNull);
    expect(second, isNotNull);
    expect(
      first,
      isNot(equals(second)),
      reason: 'the water surface did not move between two frames',
    );
  });
}

Future<Uint8List?> _pixels(WidgetTester tester, GlobalKey key) async {
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late Uint8List? bytes;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    bytes = data?.buffer.asUint8List();
    image.dispose();
  });
  return bytes;
}
