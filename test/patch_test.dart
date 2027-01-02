import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:madar_app/services/fast_download.dart';
import 'package:madar_app/services/patch.dart';

List<int> int64(int v) =>
    (ByteData(8)..setInt64(0, v, Endian.little)).buffer.asUint8List();

void main() {
  test('a patch rebuilds the new file', () {
    final old = Uint8List.fromList([10, 20, 30, 40, 50]);
    // Take 3 old bytes (+1 on the last), add 2 new, skip one old, take 1.
    final patch = gzip.encode([
      ...ascii.encode('MDR1'),
      ...int64(6),
      ...int64(2),
      ...int64(3), ...int64(2), ...int64(1),
      ...int64(1), ...int64(0), ...int64(0),
      ...int64(4),
      0, 0, 1, 0,
      7, 8,
    ]);
    expect(applyPatch(old, patch), [10, 20, 31, 7, 8, 50]);
  });

  test('several connections give back the same bytes', () async {
    final data = List<int>.generate(1000003, (i) => i % 251);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    var calls = 0;
    server.listen((req) {
      calls++;
      final r = req.headers.value('range')!.substring(6).split('-');
      final from = int.parse(r[0]), to = int.parse(r[1]);
      req.response
        ..statusCode = 206
        ..headers.set('content-range', 'bytes $from-$to/${data.length}')
        ..add(data.sublist(from, to + 1))
        ..close();
    });
    final dir = await Directory.systemTemp.createTemp('madar-fast');
    final out = File('${dir.path}/a.apk');
    final ok = await fastDownload(
        'http://127.0.0.1:${server.port}/a', out, (_, _) {});
    expect(ok, isTrue);
    expect(await out.readAsBytes(), data);
    expect(calls, 5);
    await server.close(force: true);
    await dir.delete(recursive: true);
  });
}
