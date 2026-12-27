import '../models/network_models.dart';

const List<DnsPreset> kDnsPresets = [
  DnsPreset(
    id: 'family',
    name: 'الوضع العائلي الآمن',
    badge: 'حماية الأطفال',
    provider: 'Cloudflare for Families',
    description: 'يحجب المواقع الإباحية والضارة تلقائياً لجميع أجهزة البيت بدون تطبيقات إضافية.',
    primary: '1.1.1.3',
    secondary: '1.0.0.3',
    basePingMs: 34,
  ),
  DnsPreset(
    id: 'adblock',
    name: 'مانع الإعلانات والتتبع',
    badge: 'توفير باقة',
    provider: 'AdGuard DNS',
    description: 'يقلل الإعلانات والمتتبعات في التصفح والتطبيقات مما يوفر من الجيجات.',
    primary: '94.140.14.14',
    secondary: '94.140.15.15',
    basePingMs: 48,
  ),
  DnsPreset(
    id: 'gaming',
    name: 'الأسرع للألعاب',
    badge: 'أقل بينج',
    provider: 'Cloudflare + Google',
    description: 'أسرع استجابة DNS مناسبة للألعاب الأونلاين ومكالمات الفيديو.',
    primary: '1.1.1.1',
    secondary: '8.8.8.8',
    basePingMs: 27,
  ),
  DnsPreset(
    id: 'security',
    name: 'حماية أمنية قصوى',
    badge: 'ضد التصيّد',
    provider: 'Quad9',
    description: 'يحمي من روابط النصب والبرمجيات الخبيثة والتصيد الإلكتروني.',
    primary: '9.9.9.9',
    secondary: '149.112.112.112',
    basePingMs: 54,
  ),
  DnsPreset(
    id: 'isp',
    name: 'الافتراضي لمزود الخدمة',
    badge: 'تلقائي',
    provider: 'ISP Auto DNS',
    description: 'استخدام خوادم DNS الخاصة بشركة الإنترنت كما كانت من المصنع.',
    primary: '163.121.128.134',
    secondary: '163.121.128.135',
    basePingMs: 42,
  ),
];

DnsPreset findDnsPreset(String id) {
  return kDnsPresets.firstWhere(
    (p) => p.id == id,
    orElse: () => kDnsPresets.first,
  );
}
