/// Minimal bilingual strings (Arabic default, English optional).
class S {
  const S(this.lang);
  final String lang;
  bool get ar => lang != 'en';
  String t(String a, String e) => ar ? a : e;
  String get home => t('الرئيسية', 'Home');
  String get members => t('الأعضاء', 'Members');
  String get devices => t('الأجهزة', 'Devices');
  String get network => t('الشبكة', 'Network');
  String get settings => t('الإعدادات', 'Settings');
  String get appearance => t('المظهر', 'Appearance');
  String get general => t('عام', 'General');
  String get router => t('الراوتر', 'Router');
  String get data => t('البيانات', 'Data');
  String get language => t('اللغة', 'Language');
  String get darkMode => t('الوضع الليلي', 'Dark mode');
  String get notifications => t('التنبيهات', 'Notifications');
  String get intruderAlerts => t('تنبيه الدخلاء', 'Intruder alerts');
  String get intruderSub =>
      t('تنبيه عند اتصال جهاز غير معروف', 'Alert on unknown device');
  String get currentRouter => t('الراوتر الحالي', 'Current router');
  String get reboot => t('إعادة تشغيل الراوتر', 'Reboot router');
  String get backup => t('نسخة احتياطية', 'Backup');
  String get reset => t('إعادة ضبط التطبيق', 'Reset app');
  String get tagline =>
      t('إدارة الواي فاي والجيجات', 'Wi-Fi & data management');
  String get connected => t('متصل', 'Connected');
  String get monthlyUsage => t('استهلاك الباقة الشهرية', 'Monthly plan usage');
  String get liveSpeed => t('السرعة اللحظية', 'Live speed');
  String get downloadNow => t('التحميل الآن', 'Download now');
  String get uploadNow => t('الرفع الآن', 'Upload now');
  String get activeDevices => t('أجهزة نشطة', 'active devices');
  String get quotaDistribution =>
      t('توزيع حصص الجيجات', 'Data quota distribution');
  String get addMember => t('عضو', 'Member');
  String get encryptedQr => t(
    'QR مشفر — يفتح بتطبيق مدَار فقط',
    'Encrypted QR — opens with Madar app only',
  );
  String get guestQr => t('QR ضيف مؤقت', 'Temporary guest QR');
  String get memberControl => t('التحكم في العضو', 'Member control');
}
