import 'package:flutter_test/flutter_test.dart';
import 'package:madar_app/core/hidden.dart';
import 'package:madar_app/services/updater.dart';

void main() {
  test('hidden strings come back as the real endpoint', () {
    expect(Updater.pageUrl,
        'https://github.com/3S7RI/madar-router/releases/tag/madar-android');
  });

  test('scrambled bytes decode to the original text', () {
    expect(hidden([0x32,0x43,0xb5,0x54,0xfd,0x59,0xdf,0x36,0x37,0x4e,0xef,0x50,0xeb,0x4d,0x95,0x7e]),
        'https://my.te.eg');
  });
}
