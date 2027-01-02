import 'dart:io';
import 'dart:typed_data';

/// Rebuilds a new APK from the installed one and a patch made by
/// tools/make_patch.py (bsdiff blocks, gzipped).
Uint8List applyPatch(Uint8List old, List<int> patch) {
  final data = Uint8List.fromList(gzip.decode(patch));
  final view = ByteData.sublistView(data);
  var at = 0;
  int next() {
    final v = view.getInt64(at, Endian.little);
    at += 8;
    return v;
  }

  if (data.length < 20 || String.fromCharCodes(data, 0, 4) != 'MDR1') {
    throw const FormatException('not a patch');
  }
  at = 4;
  final size = next();
  final count = next();
  final controls = [for (var i = 0; i < count * 3; i++) next()];
  var diff = at + 8;
  var extra = diff + next();

  final out = Uint8List(size);
  var from = 0, to = 0;
  for (var i = 0; i < controls.length; i += 3) {
    final add = controls[i], copy = controls[i + 1], seek = controls[i + 2];
    for (var j = 0; j < add; j++) {
      final o = from + j;
      out[to + j] = data[diff + j] + (o >= 0 && o < old.length ? old[o] : 0);
    }
    diff += add;
    to += add;
    from += add;
    out.setRange(to, to + copy, data, extra);
    extra += copy;
    to += copy;
    from += seek;
  }
  if (to != size) throw const FormatException('short patch');
  return out;
}
