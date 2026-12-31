import 'package:flutter/rendering.dart' show debugPrintRebuildDirtyWidgets;
import 'package:flutter_test/flutter_test.dart';
import 'package:madar_app/main.dart';
import 'package:madar_app/state/madar_controller.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('perf probe', (tester) async {
    tester.view.physicalSize = const Size(1170, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final controller = MadarController(loadPersisted: false);
    final sw = Stopwatch()..start();
    await tester.pumpWidget(MadarApp(controller: controller, skipIntro: true));
    await tester.pump(const Duration(milliseconds: 500));
    sw.stop();
    debugPrint('FIRST_FRAME_MS ${sw.elapsedMilliseconds}');

    var blurs = 0;
    var area = 0.0;
    for (final e in tester.allElements) {
      if (e.widget is BackdropFilter) {
        final ro = e.renderObject;
        if (ro is RenderBox && ro.hasSize) {
          blurs++;
          area += ro.size.width * ro.size.height;
        }
      }
    }
    debugPrint('BLUR_LAYERS $blurs AREA ${area.round()}');
    debugPrint('ACTIVE_TICKERS ${tester.binding.transientCallbackCount}');

    // 60 frames of the running animations, timed.
    final t = Stopwatch()..start();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    t.stop();
    debugPrint('PUMP60_MS ${t.elapsedMilliseconds} PER_FRAME_MS ${(t.elapsedMilliseconds / 60).toStringAsFixed(3)}');
    debugPrint('ACTIVE_TICKERS_AFTER ${tester.binding.transientCallbackCount}');

    // Who rebuilds on a frame where only the water moved?
    debugPrintRebuildDirtyWidgets = true;
    await tester.pump(const Duration(milliseconds: 16));
    debugPrintRebuildDirtyWidgets = false;
  });
}
