import '../models/network_models.dart';

/// Line Quality Doctor (دكتور الخط الأرضي)
/// Converts raw DSL SNR, Attenuation, sync speeds, and CRC errors
/// into an Arabic health score (0-100), severity, issues, and practical advice.
class LineDoctor {
  static LineDiagnosis diagnose(LineStats stats) {
    var score = 100;
    final issues = <String>[];
    final tips = <String>[];

    if (stats.snrDown < 6) {
      score -= 42;
      issues.add(
        'تشويش مرتفع جداً (SNR Down = ${stats.snrDown.toStringAsFixed(1)} dB) أقل من الحد الآمن 6 dB — سبب مباشر للتقطيع.',
      );
      tips.add(
        'راجع السلك الأرضي والسبليتر (Splitter) وجرّب توصيل الراوتر بأول بوكس حرارة مباشرة.',
      );
    } else if (stats.snrDown < 10) {
      score -= 22;
      issues.add(
        'تشويش متوسط (SNR Down = ${stats.snrDown.toStringAsFixed(1)} dB) يجعل الخط حساساً للرطوبة والتشويش.',
      );
      tips.add('تأكد من عدم وجود لحامات يدوية أو وصلات مكشوفة في السلك.');
    } else if (stats.snrDown < 12) {
      score -= 8;
    }

    if (stats.attenuationDown > 40) {
      score -= 22;
      issues.add(
        'توهين الإشارة عالي (${stats.attenuationDown.toStringAsFixed(1)} dB) بسبب المسافة أو مقاومة السلك.',
      );
      tips.add('استخدم سلك نحاس صافي بقطر جيد إذا كانت المسافة طويلة.');
    } else if (stats.attenuationDown > 25) {
      score -= 10;
    }

    if (stats.crcErrors > 500) {
      score -= 24;
      issues.add(
        'أخطاء حزم كثيرة جداً (CRC = ${stats.crcErrors}) تسبب لاج وتأخير تحميل الصفحات.',
      );
      tips.add('اطلب من الدعم الفني عمل Reset أو تغيير البورت على الكابينة.');
    } else if (stats.crcErrors > 100) {
      score -= 10;
      issues.add(
        'تم تسجيل ${stats.crcErrors} خطأ CRC؛ يُنصح بإعادة تشغيل الراوتر ومراقبة القيمة.',
      );
    }

    if (stats.snrUp < 6) {
      score -= 12;
      issues.add(
        'هامش تشويش الرفع ضعيف (SNR Up = ${stats.snrUp.toStringAsFixed(1)} dB).',
      );
    }

    final efficiencyPct = stats.maxDownMbps > 0
        ? (stats.syncDownMbps / stats.maxDownMbps * 100).round().clamp(0, 100)
        : 0;

    if (stats.maxDownMbps >= 45 && stats.syncDownMbps <= 32) {
      tips.add(
        'خطك يتحمل نظرياً حتى ${stats.maxDownMbps.toStringAsFixed(0)} ميجابت — تقدر ترقي الباقة لو حابب.',
      );
    }

    score = score.clamp(5, 100);

    var grade = 'ممتاز';
    var severity = EventSeverity.success;
    var summary = 'الخط الأرضي مستقر جداً وقادر يشغل السرعة الحالية بثبات عالي.';

    if (score < 50) {
      grade = 'يحتاج صيانة';
      severity = EventSeverity.error;
      summary = 'هناك مشاكل واضحة في جودة الخط الأرضي تسبب تقطيعاً أو بطئاً.';
    } else if (score < 75) {
      grade = 'مقبول';
      severity = EventSeverity.warning;
      summary = 'الخط يعمل بشكل مقبول لكن توجد ملاحظات تستحق المراجعة.';
    } else if (score < 90) {
      grade = 'جيد جداً';
      severity = EventSeverity.success;
      summary = 'الأداء العام ممتاز مع هامش استقرار جيد لمعظم الاستخدامات.';
    }

    if (tips.isEmpty) {
      tips.add('التوصيلة الحالية ممتازة للألعاب الأونلاين ومشاهدة الفيديو بجودة عالية.');
    }

    return LineDiagnosis(
      score: score,
      grade: grade,
      severity: severity,
      summary: summary,
      efficiencyPct: efficiencyPct,
      stats: stats,
      issues: issues,
      tips: tips,
    );
  }
}
