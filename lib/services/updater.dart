// Updates the app from the project's downloads page.
import 'dart:convert';
import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

class Updater {
  /// Set by the build on GitHub; 0 in local builds and tests.
  static const build = int.fromEnvironment('BUILD');
  static const _repo = '3S7RI/madar-router';
  static const _files = 'https://github.com/$_repo/releases/download/downloads';

  static String? get _platform => Platform.isWindows
      ? 'windows'
      : Platform.isAndroid
          ? 'android'
          : null;

  /// True when the downloads page has a newer build than this one.
  static Future<bool> available() async {
    if (build == 0 || _platform == null) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client
          .getUrl(Uri.parse('https://api.github.com/repos/$_repo/releases/tags/downloads'));
      req.headers.set('User-Agent', 'madar-app');
      final res = await req.close().timeout(const Duration(seconds: 15));
      final body = jsonDecode(await res.transform(utf8.decoder).join()) as Map;
      final m = RegExp('$_platform-build:(\\d+)').firstMatch('${body['body']}');
      return m != null && int.parse(m.group(1)!) > build;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  /// Windows: downloads, replaces the app's files and opens it again.
  /// Android: opens the new APK; the system asks to install it over this one.
  static Future<void> install(void Function(double) progress) async {
    if (Platform.isAndroid) {
      final ok = await launchUrl(Uri.parse('$_files/madar-android.apk'),
          mode: LaunchMode.externalApplication);
      if (!ok) throw Exception('مقدرتش أفتح رابط التحميل.');
      return;
    }
    final temp = await Directory.systemTemp.createTemp('madar_update');
    final zip = File('${temp.path}\\madar.zip');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(Uri.parse('$_files/madar-windows.zip'));
      final res = await req.close();
      if (res.statusCode != 200) throw Exception('التحميل فشل (${res.statusCode}).');
      final out = zip.openWrite();
      var got = 0;
      await for (final chunk in res.timeout(const Duration(seconds: 40))) {
        out.add(chunk);
        got += chunk.length;
        if (res.contentLength > 0) progress(got / res.contentLength);
      }
      await out.close();
    } finally {
      client.close();
    }

    final exe = Platform.resolvedExecutable;
    final dir = File(exe).parent.path;
    // Fail here, while the app is still open, if the folder cannot be written.
    final probe = File('$dir\\.update');
    await probe.writeAsString('');
    await probe.delete();

    String q(String s) => "'${s.replaceAll("'", "''")}'";
    final script = File('${temp.path}\\update.ps1');
    // The BOM makes Windows PowerShell read Arabic folder names correctly.
    await script.writeAsString('\uFEFF'
        'Wait-Process -Id $pid -Timeout 30 -ErrorAction SilentlyContinue\n'
        'Start-Sleep -Seconds 1\n'
        'try { Expand-Archive -LiteralPath ${q(zip.path)} -DestinationPath ${q(dir)} -Force -ErrorAction Stop }\n'
        'finally { Start-Process -FilePath ${q(exe)} -WorkingDirectory ${q(dir)} }\n');
    await Process.start(
      'powershell',
      ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', script.path],
      mode: ProcessStartMode.detached,
    );
    exit(0);
  }
}
