// Updates the app from its own release, madar-android.
//
// The build stamp lives in the release notes as `android-build:<code>`, and the
// APK's own version code is the same number, so "newer" is a numeric compare.
// Android downloads the file and hands it to the system installer; nothing is
// installed silently.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show MethodChannel;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// One newer build the app could move to.
class MadarUpdate {
  const MadarUpdate({
    required this.code,
    required this.name,
    required this.apkUrl,
  });

  final int code;
  final String name;
  final String apkUrl;
}

class Updater {
  /// Set by the build on GitHub; 0 in local builds and tests.
  static const build = int.fromEnvironment('BUILD');
  static const _repo = '3S7RI/madar-router';
  static const _tag = 'madar-android';
  static const _asset = 'madar-android.apk';
  static const _files = 'https://github.com/$_repo/releases/download';

  /// Two checks in the same moment (start plus resume) collapse into one.
  static const minGap = Duration(seconds: 30);
  static const _lastCheckKey = 'madar_update_checked_at';
  static const _skipKey = 'madar_update_skipped_code';

  static const _channel = MethodChannel('madar/installer');

  static String get pageUrl => 'https://github.com/$_repo/releases/tag/$_tag';

  static bool get supported => Platform.isAndroid || Platform.isWindows;

  /// The version code this build carries.
  static Future<int> currentCode() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final n = int.tryParse(info.buildNumber);
      if (n != null && n > 0) return n;
    } catch (_) {
      // Fall back to the compile-time stamp.
    }
    return build;
  }

  static Future<String> currentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version.isEmpty ? '1.0.0' : info.version;
    } catch (_) {
      return '1.0.0';
    }
  }

  /// The newest published build, or null when this one is current, the check
  /// is too soon, or the user already waved this version away.
  static Future<MadarUpdate?> check({bool force = false}) async {
    if (!supported) return null;
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = prefs.getInt(_lastCheckKey) ?? 0;
    if (!force && now - last < minGap.inMilliseconds) return null;
    // Stamped before the request: a failed call backs off to the next tick
    // instead of retrying in a loop.
    await prefs.setInt(_lastCheckKey, now);

    final remote = await _newest();
    if (remote == null) return null;
    final current = await currentCode();
    if (remote.code <= current) return null;
    if (!force && prefs.getInt(_skipKey) == remote.code) return null;
    return remote;
  }

  /// Remembers that this version was dismissed, so it stops asking.
  static Future<void> skip(int code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_skipKey, code);
  }

  static Future<MadarUpdate?> _newest() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.getUrl(
        Uri.parse('https://api.github.com/repos/$_repo/releases/tags/$_tag'),
      );
      req.headers
        ..set('User-Agent', 'madar-app')
        ..set('Accept', 'application/vnd.github+json');
      final res = await req.close().timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(await res.transform(utf8.decoder).join()) as Map;
      final notes = '${body['body']}';
      final m = RegExp(r'android-build:(\d+)').firstMatch(notes);
      if (m == null) return null;
      final code = int.parse(m.group(1)!);
      var url = '$_files/$_tag/$_asset';
      final assets = (body['assets'] as List?) ?? const [];
      for (final a in assets.cast<Map>()) {
        if ('${a['name']}' == _asset) {
          url = '${a['browser_download_url'] ?? url}';
          break;
        }
      }
      return MadarUpdate(
        code: code,
        name: '${body['name'] ?? body['tag_name'] ?? ''}',
        apkUrl: url,
      );
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  /// Downloads the new build and hands it to the system installer.
  /// Returns a message for the user when it could not start, or null when the
  /// installer took over.
  static Future<String?> install(
    MadarUpdate update,
    void Function(double) progress,
  ) async {
    if (Platform.isWindows) return _installWindows(progress);
    if (!Platform.isAndroid) return 'التحديث مش متاح على الجهاز ده.';

    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    await dir.create(recursive: true);
    final file = File('${dir.path}/$_asset');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(Uri.parse(update.apkUrl));
      req.headers.set('User-Agent', 'madar-app');
      final res = await req.close();
      if (res.statusCode != 200) {
        throw Exception('التحميل فشل (${res.statusCode}).');
      }
      final out = file.openWrite();
      var got = 0;
      await for (final chunk in res.timeout(const Duration(seconds: 60))) {
        out.add(chunk);
        got += chunk.length;
        if (res.contentLength > 0) progress(got / res.contentLength);
      }
      await out.close();
    } catch (e) {
      client.close();
      return '$e'.replaceFirst('Exception: ', '');
    }
    client.close();

    var canInstall = true;
    try {
      canInstall = await _channel.invokeMethod<bool>('canInstall') ?? true;
    } catch (_) {
      canInstall = true;
    }
    if (!canInstall) {
      try {
        await _channel.invokeMethod('installSettings');
      } catch (_) {
        // Fall through to the download page.
      }
      return 'اسمح لمدار إنه يثبت تطبيقات، وبعدين دوس تحديث تاني.';
    }

    var started = false;
    try {
      started = await _channel.invokeMethod<bool>('install', {'path': file.path}) ?? false;
    } catch (_) {
      started = false;
    }
    if (!started) {
      final ok = await launchUrl(
        Uri.parse(update.apkUrl),
        mode: LaunchMode.externalApplication,
      );
      return ok
          ? 'مقدرتش أفتح المثبّت، فتحتلك صفحة التحميل.'
          : 'مقدرتش أفتح المثبّت ولا صفحة التحميل.';
    }
    return null;
  }

  /// Windows: downloads, replaces the app's files and opens it again.
  static Future<String?> _installWindows(void Function(double) progress) async {
    final temp = await Directory.systemTemp.createTemp('madar_update');
    final zip = File('${temp.path}\\madar.zip');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(
        Uri.parse('$_files/downloads/madar-windows.zip'),
      );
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
    } catch (e) {
      return '$e'.replaceFirst('Exception: ', '');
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
