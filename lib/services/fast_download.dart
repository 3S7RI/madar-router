import 'dart:io';

/// Downloads [url] over several connections at once. Each piece keeps its own
/// file, so a dropped connection resumes instead of starting over.
///
/// False when the server does not serve ranges or a piece keeps failing; the
/// caller then downloads the ordinary way.
Future<bool> fastDownload(
  String url,
  File out,
  void Function(int got, int total) onBytes, {
  int pieces = 4,
}) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20)
    ..autoUncompress = false;
  Future<HttpClientResponse> ask(int from, int to) async {
    final req = await client.getUrl(Uri.parse(url));
    req.headers
      ..set('User-Agent', 'madar-app')
      ..set(HttpHeaders.rangeHeader, 'bytes=$from-$to');
    return req.close().timeout(const Duration(seconds: 30));
  }

  try {
    final probe = await ask(0, 0);
    final range = probe.headers.value(HttpHeaders.contentRangeHeader) ?? '';
    await probe.drain<void>();
    final total = int.tryParse(range.split('/').last) ?? 0;
    if (probe.statusCode != 206 || total <= 0) return false;

    final size = (total / pieces).ceil();
    final got = List<int>.filled(pieces, 0);
    var reported = 0;
    void report() {
      final sum = got.fold(0, (a, b) => a + b);
      if (sum - reported >= 256 * 1024 || sum == total) {
        reported = sum;
        onBytes(sum, total);
      }
    }

    Future<bool> piece(int i) async {
      final start = i * size;
      final end = (start + size > total ? total : start + size) - 1;
      if (start > end) return true;
      final want = end - start + 1;
      final file = File('${out.path}.$total.$i');
      for (var attempt = 0; attempt < 3; attempt++) {
        var have = await file.exists() ? await file.length() : 0;
        if (have > want) {
          await file.delete();
          have = 0;
        }
        got[i] = have;
        if (have == want) return true;
        IOSink? sink;
        try {
          final res = await ask(start + have, end);
          if (res.statusCode != 206) return false;
          sink = file.openWrite(mode: FileMode.append);
          await for (final chunk in res.timeout(const Duration(seconds: 30))) {
            sink.add(chunk);
            got[i] += chunk.length;
            report();
          }
        } catch (_) {
          // The next attempt resumes from what was written.
        } finally {
          await sink?.close();
        }
        if (await file.exists() && await file.length() == want) return true;
      }
      return false;
    }

    final done = await Future.wait([for (var i = 0; i < pieces; i++) piece(i)]);
    if (done.contains(false)) return false;
    final sink = out.openWrite();
    final parts = [
      for (var i = 0; i < pieces; i++) File('${out.path}.$total.$i'),
    ];
    for (final p in parts) {
      if (await p.exists()) await sink.addStream(p.openRead());
    }
    await sink.close();
    for (final p in parts) {
      if (await p.exists()) await p.delete();
    }
    onBytes(total, total);
    return await out.length() == total;
  } catch (_) {
    return false;
  } finally {
    client.close(force: true);
  }
}
