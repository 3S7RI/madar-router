// The real package numbers from WE (my.te.eg). Request formats ported from
// WE Quota Monitor (https://github.com/asstt765/we-quota-monitor),
// MIT License, Copyright (c) 2026 WE Quota Monitor Contributors.
//
// The captcha is shown to the user and typed by hand. The password is never
// saved; only the signed-in session is.
import '../core/hidden.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class WeQuota {
  const WeQuota({
    required this.offer,
    required this.total,
    required this.used,
    required this.remain,
    required this.daysLeft,
    required this.at,
  });

  final String offer;
  final double total, used, remain;
  final int? daysLeft;
  final DateTime at;

  Map<String, dynamic> toJson() => {
        'offer': offer,
        'total': total,
        'used': used,
        'remain': remain,
        'daysLeft': daysLeft,
        'at': at.millisecondsSinceEpoch,
      };

  factory WeQuota.fromJson(Map<String, dynamic> j) => WeQuota(
        offer: '${j['offer'] ?? ''}',
        total: (j['total'] as num).toDouble(),
        used: (j['used'] as num).toDouble(),
        remain: (j['remain'] as num).toDouble(),
        daysLeft: (j['daysLeft'] as num?)?.toInt(),
        at: DateTime.fromMillisecondsSinceEpoch((j['at'] as num).toInt()),
      );
}

class WeError implements Exception {
  WeError(this.message, {this.expired = false});
  final String message;
  final bool expired;
  @override
  String toString() => message;
}

class WeClient {
  static final _api = hidden([0x32,0x43,0xb5,0x54,0xfd,0x59,0xdf,0x36,0x3b,0x47,0xa8,0x09,0xe3,0x1a,0xde,0x6d,0x3f,0x19,0xa4,0x43,0xa1,0x06,0x93,0x71,0x3b,0x59,0xaf,0x41,0xe2,0x4c,0x83,0x7c,0x28,0x41,0xa8,0x47,0xeb,0x4c,0x92,0x7c,0x29,0x56,0xb1,0x54,0xa1,0x01,0x91,0x6a,0x3f,0x18,0xb3,0x41,0xfd,0x17,0xdf,0x7b,0x2f,0x44,0xa8,0x57,0xeb,0x11,0x86,0x70,0x39,0x52]);

  /// What is needed to read the package again without signing in.
  Map<String, dynamic> session = {};
  final Map<String, String> _cookies = {};
  String _captchaToken = '';
  String _fbb = '';
  String _password = '';

  bool get signedIn => session['csrf'] != null;

  void restore(Map<String, dynamic> saved) {
    session = Map<String, dynamic>.from(saved);
    _cookies
      ..clear()
      ..addAll(Map<String, String>.from((saved['cookies'] as Map?) ?? {}));
  }

  Future<Map<String, dynamic>> _post(String url, Map<String, dynamic> body,
      {bool auth = true}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.postUrl(Uri.parse(url));
      req.headers
        ..set('Content-Type', 'application/json')
        ..set('Accept', 'application/json, text/plain, */*')
        ..set('Origin', hidden([0x32,0x43,0xb5,0x54,0xfd,0x59,0xdf,0x36,0x37,0x4e,0xef,0x50,0xeb,0x4d,0x95,0x7e]))
        ..set('Referer', hidden([0x32,0x43,0xb5,0x54,0xfd,0x59,0xdf,0x36,0x37,0x4e,0xef,0x50,0xeb,0x4d,0x95,0x7e,0x75]))
        ..set('User-Agent',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36');
      if (auth) {
        req.headers
          ..set('channelid', '702')
          ..set('isselfcare', 'true');
        final csrf = session['csrf'];
        if (csrf != null) req.headers.set('csrftoken', '$csrf');
      }
      if (_cookies.isNotEmpty) {
        req.headers.set('Cookie',
            _cookies.entries.map((e) => '${e.key}=${e.value}').join('; '));
      }
      req.add(utf8.encode(jsonEncode(body)));
      final res = await req.close().timeout(const Duration(seconds: 25));
      for (final line in res.headers[HttpHeaders.setCookieHeader] ?? const <String>[]) {
        final pair = line.split(';').first;
        final i = pair.indexOf('=');
        if (i > 0) _cookies[pair.substring(0, i).trim()] = pair.substring(i + 1);
      }
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 25));
      return jsonDecode(text) as Map<String, dynamic>;
    } on WeError {
      rethrow;
    } on FormatException {
      throw WeError('موقع WE رد رد غير متوقع. جرب تاني بعد شوية.');
    } catch (_) {
      throw WeError('مقدرتش أوصل لموقع WE. راجع اتصال الإنترنت.');
    } finally {
      client.close();
    }
  }

  static bool _ok(Map v) => '${(v['header'] as Map?)?['retCode']}' == '0';

  static String _why(Map v) {
    final h = (v['header'] as Map?) ?? {};
    return '${h['retMsg'] ?? h['errorMsg'] ?? h['retCode'] ?? 'خطأ'}';
  }

  /// Starts signing in. Returns the captcha picture the user has to read, or
  /// null when WE did not ask for one and the sign-in already finished.
  Future<Uint8List?> start(String landline, String password) async {
    var n = landline.replaceAll(RegExp(r'\D'), '');
    if (!n.startsWith('0') || n.length < 9 || n.length > 10) {
      throw WeError('اكتب رقم الأرضي بكود المحافظة، مثلاً 0223456789.');
    }
    if (password.isEmpty) throw WeError('اكتب باسورد حساب My WE.');
    session = {};
    _cookies.clear();
    _fbb = 'FBB${n.substring(1)}';
    _password = password;
    final cap = await _post(
        hidden([0x32,0x43,0xb5,0x54,0xfd,0x59,0xdf,0x36,0x39,0x56,0xb1,0x50,0xed,0x0b,0x91,0x37,0x2e,0x52,0xef,0x41,0xe9,0x4c,0x91,0x69,0x33,0x18,0x82,0x45,0xfe,0x17,0x93,0x71,0x3b,0x18,0x86,0x41,0xe0,0x06,0x82,0x78,0x2e,0x52,0x82,0x45,0xfe,0x17,0x93,0x71,0x3b]),
        {'merchantName': 'E-Care', 'serviceName': 'Login', 'identifier': n},
        auth: false);
    _captchaToken = '${cap['token'] ?? ''}';
    if ('${cap['status']}'.toLowerCase() == 'blocked' || _captchaToken.isEmpty) {
      throw WeError('WE وقفت المحاولات مؤقتاً. استنى شوية وجرب تاني.');
    }
    final image = '${cap['captcha'] ?? ''}';
    if (cap['requireInteraction'] == true && image.isNotEmpty) {
      return base64Decode(image.substring(image.indexOf(',') + 1));
    }
    await finish(null);
    return null;
  }

  Future<void> finish(String? code) async {
    final v = await _post('$_api/v1/auth/userAuthenticate', {
      'acctId': _fbb,
      'password': _password,
      'appLocale': 'en-US',
      'isSelfcare': 'Y',
      'isMobile': 'N',
      'imgCacheKey': _captchaToken,
      if (code != null) 'imgCode': code.trim(),
    });
    if (!_ok(v)) {
      final no = '${(v['header'] as Map?)?['errorNo']}';
      throw WeError(switch (no) {
        '60301023110815001' => 'رقم الأرضي أو الباسورد غلط.',
        '60301023110815002' => 'محاولات غلط كتير. استنى شوية.',
        '60301025072100004' => 'كود الصورة غلط أو انتهى.',
        _ => 'WE رفضت الدخول: ${_why(v)}',
      });
    }
    final body = (v['body'] as Map?) ?? {};
    final csrf = '${body['token'] ?? ''}';
    final sub = '${(body['subscriber'] as Map?)?['subscriberId'] ?? ''}';
    if (csrf.isEmpty || sub.isEmpty) throw WeError('WE ما رجعتش بيانات الجلسة.');
    session = {'csrf': csrf, 'subscriberId': sub, 'fbb': _fbb, 'cookies': _cookies};
    _password = '';
  }

  static double _num(Object? v) => double.tryParse('$v') ?? 0;

  static double _gb(double v, String unit) => switch (unit.toUpperCase()) {
        'MB' || '1108' => v / 1024,
        'KB' || '1107' => v / 1048576,
        'BYTE' || 'BYTES' || '1106' => v / 1073741824,
        'TB' || '1110' => v * 1024,
        'GB' || '1109' || '' => v,
        _ => -1, // voice or SMS
      };

  Future<WeQuota> fetch() async {
    if (!signedIn) throw WeError('سجل دخول حساب WE الأول.', expired: true);
    final offers = await _post('$_api/cz/v1/auth/getSubscribedOfferings',
        {'msisdn': session['fbb'], 'numberServiceType': 'FBB', 'groupId': ''});
    if (!_ok(offers)) throw WeError('جلسة WE انتهت. سجل دخول تاني.', expired: true);
    final list = ((offers['body'] as Map?)?['offeringList'] as List?) ?? [];
    if (list.isEmpty) throw WeError('WE ما رجعتش باقة للخط ده.');
    final main = list.cast<Map>().firstWhere((o) => '${o['main']}' == 'true',
        orElse: () => list.first as Map);
    final units = await _post('$_api/cz/cbs/bb/queryFreeUnit', {
      'subscriberId': session['subscriberId'],
      'mainOfferId': '${main['mainOfferingId'] ?? main['offerId']}',
    });
    if (!_ok(units)) throw WeError('جلسة WE انتهت. سجل دخول تاني.', expired: true);
    var total = 0.0, remain = 0.0;
    int? expire;
    for (final g in ((units['body'] as List?) ?? []).cast<Map>()) {
      final details = (g['freeUnitBeanDetailList'] as List?) ?? [g];
      for (final d in details.cast<Map>()) {
        final unit = '${d['measureUnitName'] ?? d['measureUnit'] ?? g['measureUnitName'] ?? g['measureUnit'] ?? ''}';
        final t = _gb(_num(d['initialAmount'] ?? d['total']), unit);
        final r = _gb(_num(d['currentAmount'] ?? d['remain']), unit);
        if (t <= 0 || r < 0) continue;
        total += t;
        remain += r;
        expire ??= int.tryParse('${d['expireTime']}');
      }
    }
    if (total <= 0) throw WeError('مفيش باقة إنترنت شغالة راجعة من WE.');
    expire ??= int.tryParse('${main['renewalDate']}');
    final days = expire == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(expire).difference(DateTime.now()).inDays;
    session['cookies'] = _cookies;
    return WeQuota(
      offer: '${main['offerArName'] ?? main['offerEnName'] ?? main['offeringName'] ?? ''}',
      total: total,
      used: (total - remain).clamp(0, total).toDouble(),
      remain: remain,
      daysLeft: days != null && days >= 0 && days < 400 ? days : null,
      at: DateTime.now(),
    );
  }
}
