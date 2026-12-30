/// Turns anything thrown into a sentence a person can read.
///
/// No exception text, URI, class name or stack detail is ever passed through
/// to the screen: our own messages are in Arabic and go as they are, and
/// everything else becomes one plain sentence.
String plainError(Object error, {String? fallback}) {
  final raw = '$error'
      .replaceFirst('Exception: ', '')
      .replaceFirst('Unsupported operation: ', '')
      .trim();
  final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(raw);
  final technical = raw.contains('uri=') ||
      raw.contains('Exception') ||
      raw.contains('SocketException') ||
      raw.contains('http://') ||
      raw.contains('https://') ||
      raw.contains('.dart') ||
      raw.contains('#'); 
  if (hasArabic && !technical) return raw;

  final s = raw.toLowerCase();
  if (s.contains('broken pipe') ||
      s.contains('connection closed') ||
      s.contains('connection reset') ||
      s.contains('socketexception') ||
      s.contains('connection refused')) {
    return 'الاتصال بالراوتر اتقطع في نص القراءة. جرّب تحديث تاني.';
  }
  if (s.contains('timeout') || s.contains('timed out')) {
    return 'الراوتر اتأخر في الرد. جرّب تاني.';
  }
  if (s.contains('handshake') || s.contains('certificate')) {
    return 'مقدرناش نتصل بالخدمة بأمان. جرّب تاني بعد شوية.';
  }
  if (s.contains('401') || s.contains('403') || s.contains('sign-in refused')) {
    return 'الراوتر رفض تسجيل الدخول. راجع باسورد الراوتر.';
  }
  return fallback ?? 'حصلت مشكلة مؤقتة. جرّب تاني.';
}
