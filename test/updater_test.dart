import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:madar_app/services/updater.dart';

/// The in-app updater used to treat any renamed file as a finished download.
/// A body that ends early is not an error the stream reports, so a cut-off
/// download was renamed to .apk and handed to the installer, and every later
/// attempt reused it. These are the two cases that decides.
void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('madar-updater-test');
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<File> write(String name, List<int> bytes) async {
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes);
    return f;
  }

  final start = [0x50, 0x4b, 0x03, 0x04];
  final body = List<int>.filled(1200 * 1024, 0);
  // A zip ends with the end-of-central-directory record.
  final end = [0x50, 0x4b, 0x05, 0x06, ...List<int>.filled(18, 0)];

  test('a download that ended early is not a whole APK', () async {
    final cut = await write('cut.apk', [...start, ...body]);
    expect(await Updater.looksWhole(cut), isFalse);
  });

  test('a complete file is accepted', () async {
    final whole = await write('whole.apk', [...start, ...body, ...end]);
    expect(await Updater.looksWhole(whole), isTrue);
  });

  test('a tiny file is never accepted', () async {
    final tiny = await write('tiny.apk', [...start, ...end]);
    expect(await Updater.looksWhole(tiny), isFalse);
  });

  test('something that is not a zip is refused', () async {
    final html = await write('page.apk', List<int>.filled(1200 * 1024, 0x3c));
    expect(await Updater.looksWhole(html), isFalse);
  });
}
