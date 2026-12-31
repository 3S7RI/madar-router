// Renders real app screens (with the built-in demo data) to PNG files.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madar_app/main.dart';
import 'package:madar_app/models/network_models.dart';
import 'package:madar_app/screens/security_screen.dart';
import 'package:madar_app/state/madar_controller.dart';
import 'package:material_ui/material_ui.dart';

Future<ByteData> _file(String path) async =>
    ByteData.sublistView(await File(path).readAsBytes());

Future<void> _fonts() async {
  for (final family in ['Roboto', 'monospace']) {
    final loader = FontLoader(family);
    for (final w in [400, 500, 600, 700, 800]) {
      loader.addFont(_file('tool/shots/a$w.ttf'));
    }
    await loader.load();
  }
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest) {
    final loader = FontLoader(f['family'] as String);
    for (final a in f['fonts'] as List) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

void main() {
  testWidgets('screenshots', (tester) async {
    await tester.runAsync(_fonts);
    debugDisableShadows = false;
    // The wider Arabic font may overflow a row by a few pixels; note it, go on.
    final report = FlutterError.onError;
    FlutterError.onError = (d) => d.exceptionAsString().contains('overflowed')
        ? debugPrint('OVERFLOW ${d.exceptionAsString()}')
        : report?.call(d);
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;

    final controller = MadarController(loadPersisted: false);
    // Demo values so the screens are not empty.
    controller
      ..routerModel = 'Huawei DN8245V'
      ..members = []
      ..bundleGB = 200
      ..bundleUsedGB = 92
      ..lastReadAt = DateTime(2027, 1, 1, 21, 30)
      ..hasSpeedReading = true
      ..liveDownMbps = 18.4
      ..liveUpMbps = 3.2
      ..hasLineReading = true
      ..realLineStats = const LineStats(
        snrDown: 16.2,
        snrUp: 14.8,
        attenuationDown: 12.4,
        attenuationUp: 7.2,
        syncDownMbps: 30.2,
        syncUpMbps: 3.1,
        maxDownMbps: 54.6,
        crcErrors: 18,
        uptimeHours: 120,
      );
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
        key: key, child: MadarApp(controller: controller, skipIntro: true)));

    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    Future<void> shot(String name) async {
      await settle();
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 3);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('shots').createSync();
        File('shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    Future<void> tap(String text) async {
      final f = find.text(text);
      if (f.evaluate().isEmpty) {
        // ignore: avoid_print
        print('NOT FOUND: $text');
        return;
      }
      await tester.tap(f.last, warnIfMissed: false);
      await settle();
    }

    await shot('1_home');
    await tap('الأجهزة');
    await shot('2_devices');
    await tap('iPhone 15 Pro');
    await shot('3_device');
    tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
    await settle();
    await tap('التقارير');
    await shot('4_reports');
    await tap('الشبكة');
    await shot('5_wifi');
    await tap('دكتور الخط');
    await shot('6_line');
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => SecurityScreen(controller: controller)));
    await shot('7_security');

    debugDisableShadows = true;
    FlutterError.onError = report;
    tester.view.reset();
  });
}
