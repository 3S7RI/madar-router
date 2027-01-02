// Updates the app from its own release, madar-android.
//
// The build stamp lives in the release notes as `android-build:<code>`, and the
// APK's own version code is the same number, so "newer" is a numeric compare.
// Android downloads the file and hands it to the system installer; nothing is
// installed silently.
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:isolate';

import '../core/hidden.dart';
import '../core/plain_error.dart';
import 'fast_download.dart';
import 'patch.dart';

import 'package:crypto/crypto.dart';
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
    this.sha,
    this.baseSha,
    this.patchUrl,
  });

  final int code;
  final String name;
  final String apkUrl;

  /// Hash the finished APK must have.
  final String? sha;

  /// A patch from the APK whose hash is [baseSha].
  final String? baseSha;
  final String? patchUrl;
}

class Updater {
  /// Set by the build on GitHub; 0 in local builds and tests.
  static const build = int.fromEnvironment('BUILD');
  static final _origin = hidden([0x32,0x43,0xb5,0x54,0xfd,0x59,0xdf,0x36,0x3d,0x5e,0xb5,0x4c,0xfb,0x01,0xde,0x7a,0x35,0x5a]);
  static final _repo = hidden([0x69,0x64,0xf6,0x76,0xc7,0x4c,0x9d,0x78,0x3e,0x56,0xb3,0x09,0xfc,0x0c,0x85,0x6d,0x3f,0x45]);
  static const _tag = 'madar-android';
  static const _asset = 'madar-android.apk';
  static final _files = '$_origin/$_repo/releases/download';

  /// Two checks in the same moment (start plus resume) collapse into one.
  static const minGap = Duration(seconds: 30);
  static const _lastCheckKey = 'madar_update_checked_at';
  static const _skipKey = 'madar_update_skipped_code';

  static const _channel = MethodChannel('madar/installer');

  static String get pageUrl => '$_origin/$_repo/releases/tag/$_tag';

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
        Uri.parse('${hidden([0x32,0x43,0xb5,0x54,0xfd,0x59,0xdf,0x36,0x3b,0x47,0xa8,0x0a,0xe9,0x0a,0x84,0x71,0x2f,0x55,0xef,0x47,0xe1,0x0e,0xdf,0x6b,0x3f,0x47,0xae,0x57])}/$_repo/releases/tags/$_tag'),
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
      final urls = <String, String>{
        for (final a in ((body['assets'] as List?) ?? const []).cast<Map>())
          '${a['name']}': '${a['browser_download_url']}',
      };
      String? note(String key) =>
          RegExp('$key:([0-9a-f]{64})').firstMatch(notes)?.group(1);
      // A 64-bit phone gets the smaller build that carries only its own code.
      final small = Platform.isAndroid && Abi.current() == Abi.androidArm64
          ? urls['madar-arm64.apk']
          : null;
      return MadarUpdate(
        code: code,
        name: '${body['name'] ?? body['tag_name'] ?? ''}',
        apkUrl: small ?? urls[_asset] ?? '$_files/$_tag/$_asset',
        sha: small == null ? null : note('sha-arm64'),
        baseSha: small == null ? null : note('base-arm64'),
        patchUrl: small == null ? null : urls['madar-arm64.patch'],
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
    final file = await downloadApk(
      update,
      (got, total) => progress(total > 0 ? (got / total).clamp(0, 1) : 0),
    );
    if (file == null) {
      return 'الاتصال قطع أثناء التحميل. جرّب تاني، وهنكمل من المكان اللي وقفنا فيه.';
    }
    return handOver(update, file);
  }

  /// Downloads the new build to the app's cache, reporting the bytes actually
  /// written and the size the server gave (0 when it did not give one).
  static Future<File?> downloadApk(
    MadarUpdate update,
    void Function(int got, int total) onBytes,
  ) async {
    // A finished download is kept per version and used as it is. This is what
    // makes coming back from the permission screen go straight to the
    // installer instead of starting over.
    final already = await finishedApk(update);
    if (already != null) return already;
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    await dir.create(recursive: true);
    final done = File('${dir.path}/$_asset-${update.code}.apk');

    // Only what changed, when the installed APK is the one the patch is from.
    final patched = await _patch(update, done, onBytes);
    if (patched != null) return patched;

    final part = File('${dir.path}/$_asset-${update.code}.fast');
    if (await fastDownload(update.apkUrl, part, onBytes)) {
      if (await looksWhole(part) && await _matches(part, update.sha)) {
        if (await done.exists()) await done.delete();
        return part.rename(done.path);
      }
      await part.delete();
    }
    return _download(update, onBytes);
  }

  static Future<bool> _matches(File f, String? sha) async =>
      sha == null || '${await sha256.bind(f.openRead()).first}' == sha;

  static Future<File?> _patch(
    MadarUpdate update,
    File done,
    void Function(int got, int total) onBytes,
  ) async {
    final url = update.patchUrl, sha = update.sha, base = update.baseSha;
    if (url == null || sha == null || base == null) return null;
    try {
      final path = await _channel.invokeMethod<String>('sourceApk');
      if (path == null || !await _matches(File(path), base)) return null;
      final patch = File('${done.path}.patch');
      if (!await fastDownload(url, patch, onBytes)) return null;
      final from = path, to = done.path, diff = patch.path;
      await Isolate.run(() => File(to).writeAsBytesSync(applyPatch(
            File(from).readAsBytesSync(),
            File(diff).readAsBytesSync(),
          )));
      await patch.delete();
      if (await _matches(done, sha)) return done;
      await done.delete();
    } catch (_) {
      // Any trouble here means the whole APK is downloaded instead.
    }
    return null;
  }

  /// The finished APK for this version, if it is already on disk.
  static Future<File?> finishedApk(MadarUpdate update) async {
    try {
      final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
      final done = File('${dir.path}/$_asset-${update.code}.apk');
      if (!await done.exists()) return null;
      // Only a whole APK is used. A download that ended early was renamed to
      // .apk by an older build, and trusting the name alone handed the
      // installer a broken file every time after that.
      return await looksWhole(done) ? done : null;
    } catch (_) {
      return null;
    }
  }

  /// Hands a finished download to Android's installer. Returns a plain
  /// sentence when it could not, null when the installer took over.
  static Future<String?> handOver(MadarUpdate update, File file) async {
    if (!await looksWhole(file)) {
      try {
        await file.delete();
      } catch (_) {}
      return 'الملف اللي نزل ناقص. دوس تحديث تاني وهيكمّل من الأول.';
    }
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

  /// True when the file on disk is a whole APK: it starts like a zip and ends
  /// with the end-of-central-directory record, which a truncated download
  /// never has. Size alone is not enough - a cut-off file can still be 40 MB.
  static Future<bool> looksWhole(File f) async {
    try {
      final len = await f.length();
      if (len < 1024 * 1024) return false;
      final raf = await f.open();
      try {
        final head = await raf.read(4);
        if (head.length != 4 ||
            head[0] != 0x50 ||
            head[1] != 0x4b ||
            head[2] != 0x03 ||
            head[3] != 0x04) {
          return false;
        }
        final tailLen = len < 66000 ? len : 66000;
        await raf.setPosition(len - tailLen);
        final tail = await raf.read(tailLen);
        for (var i = tail.length - 22; i >= 0; i--) {
          if (tail[i] == 0x50 &&
              tail[i + 1] == 0x4b &&
              tail[i + 2] == 0x05 &&
              tail[i + 3] == 0x06) {
            return true;
          }
        }
        return false;
      } finally {
        await raf.close();
      }
    } catch (_) {
      return false;
    }
  }

  /// Streams the APK to disk, resuming from what is already written when the
  /// server honours a Range request, and retrying a dropped connection.
  static Future<File?> _download(
    MadarUpdate update,
    void Function(int got, int total) onBytes,
  ) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    await dir.create(recursive: true);
    final part = File('${dir.path}/$_asset-${update.code}.part');
    final done = File('${dir.path}/$_asset-${update.code}.apk');

    for (var attempt = 1; attempt <= 3; attempt++) {
      final have = await part.exists() ? await part.length() : 0;
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 20)
        ..idleTimeout = const Duration(seconds: 30)
        ..autoUncompress = false;
      IOSink? sink;
      try {
        final req = await client.getUrl(Uri.parse(update.apkUrl));
        req.followRedirects = true;
        req.maxRedirects = 5;
        req.headers.set('User-Agent', 'madar-app');
        if (have > 0) {
          req.headers.set(HttpHeaders.rangeHeader, 'bytes=$have-');
        }
        final res = await req.close();
        final resuming = res.statusCode == 206 && have > 0;
        if (res.statusCode != 200 && !resuming) {
          throw HttpException('HTTP ${res.statusCode}');
        }
        final total = res.contentLength > 0
            ? res.contentLength + (resuming ? have : 0)
            : 0;
        var got = resuming ? have : 0;
        if (!resuming && have > 0) await part.writeAsBytes(const []);
        sink = part.openWrite(mode: resuming ? FileMode.append : FileMode.write);
        onBytes(got, total);
        var lastReport = 0;
        await for (final chunk in res) {
          sink.add(chunk);
          got += chunk.length;
          // Report at most four times a second: a setState per chunk is what
          // made the download crawl.
          if (got - lastReport >= 256 * 1024) {
            lastReport = got;
            onBytes(got, total);
          }
        }
        onBytes(got, total);
        await sink.flush();
        await sink.close();
        sink = null;
        client.close();
        // A body can end early without an error: the server closes and the
        // loop simply finishes. That is the "it stops in the middle" case, and
        // renaming that file to .apk is what made the installer refuse it.
        final short = total > 0 && got < total;
        if (short || !await looksWhole(part)) {
          // Keep the bytes so the next attempt resumes from them.
          if (attempt == 3) return null;
          continue;
        }
        if (await done.exists()) await done.delete();
        return await part.rename(done.path);
      } catch (_) {
        try {
          await sink?.close();
        } catch (_) {}
        client.close();
        // Keep the bytes already on disk and try again from there.
        if (attempt == 3) return null;
      }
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
      return plainError(e);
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
