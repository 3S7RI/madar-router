import '../models/network_models.dart';

enum QuotaTrigger { none, warning80, exhaustedNotify, exhaustedThrottle, exhaustedBlock }

class QuotaEngine {
  static QuotaForecast forecast({
    required double usedGB,
    required double planGB,
    required int cycleDay,
    required int cycleLength,
  }) {
    final safePlan = planGB <= 0 ? 1.0 : planGB;
    final remaining = (safePlan - usedGB).clamp(0.0, safePlan);
    final elapsed = cycleDay < 1 ? 1 : cycleDay;
    final daysLeft = (cycleLength - cycleDay) < 1 ? 1 : (cycleLength - cycleDay);
    final avgDaily = usedGB / elapsed;
    final safeDaily = remaining / daysLeft;
    final projectedDays = avgDaily > 0 ? remaining / avgDaily : 999.0;
    final deficitDays = (daysLeft - projectedDays).ceil();
    final willFinishEarly = deficitDays > 0 && remaining < safePlan;
    final pct = (usedGB / safePlan * 100).round().clamp(0, 100);

    return QuotaForecast(
      usedGB: usedGB,
      planGB: safePlan,
      remainingGB: remaining,
      percentUsed: pct,
      daysLeft: daysLeft,
      avgDailyGB: avgDaily,
      safeDailyGB: safeDaily,
      deficitDays: deficitDays < 0 ? 0 : deficitDays,
      willFinishEarly: willFinishEarly,
    );
  }

  static QuotaTrigger evaluateMember(MemberProfile member, {required double prevPercent}) {
    final nextPercent = member.percent;
    if (nextPercent >= 100 && prevPercent < 100) {
      return switch (member.action) {
        QuotaAction.block => QuotaTrigger.exhaustedBlock,
        QuotaAction.throttle => QuotaTrigger.exhaustedThrottle,
        QuotaAction.notify => QuotaTrigger.exhaustedNotify,
      };
    }
    if (nextPercent >= 80 && prevPercent < 80) {
      return QuotaTrigger.warning80;
    }
    return QuotaTrigger.none;
  }
}
