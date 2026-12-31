import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:madar_app/core/line_doctor.dart';
import 'package:madar_app/core/quota_engine.dart';
import 'package:madar_app/drivers/huawei_driver.dart';
import 'package:madar_app/main.dart';
import 'package:madar_app/models/network_models.dart';
import 'package:madar_app/state/madar_controller.dart';
import 'package:madar_app/widgets/glass.dart';
import 'package:madar_app/widgets/madar_lockup.dart';

void main() {
  group('QuotaEngine', () {
    test('forecasts early exhaustion accurately', () {
      final fc = QuotaEngine.forecast(
        usedGB: 140,
        planGB: 200,
        cycleDay: 14,
        cycleLength: 30,
      );
      expect(fc.remainingGB, 60);
      expect(fc.daysLeft, 16);
      expect(fc.willFinishEarly, isTrue);
      expect(fc.deficitDays, greaterThan(0));
    });

    test('triggers warning80 and exhaustedBlock', () {
      final member = MemberProfile(
        id: 't1',
        name: 'تجربة',
        role: 'اختبار',
        monthlyGB: 10,
        dailyGB: 1,
        usedGB: 8.5,
        action: QuotaAction.block,
        paused: false,
        colorValue: 0xFF10B981,
      );
      expect(
        QuotaEngine.evaluateMember(member, prevPercent: 75),
        QuotaTrigger.warning80,
      );
      member.usedGB = 10.5;
      expect(
        QuotaEngine.evaluateMember(member, prevPercent: 85),
        QuotaTrigger.exhaustedBlock,
      );
    });
  });

  group('LineDoctor', () {
    test('rates clean VDSL line as excellent', () {
      final diag = LineDoctor.diagnose(
        const LineStats(
          snrDown: 16.2,
          snrUp: 14.8,
          attenuationDown: 12.4,
          attenuationUp: 7.2,
          syncDownMbps: 30.2,
          syncUpMbps: 3.1,
          maxDownMbps: 54.6,
          crcErrors: 18,
          uptimeHours: 120,
        ),
      );
      expect(diag.score, greaterThanOrEqualTo(90));
      expect(diag.severity, EventSeverity.success);
      expect(diag.issues, isEmpty);
    });

    test('detects noisy line with CRC errors', () {
      final diag = LineDoctor.diagnose(
        const LineStats(
          snrDown: 5.0,
          snrUp: 5.2,
          attenuationDown: 42.0,
          attenuationUp: 24.0,
          syncDownMbps: 12.0,
          syncUpMbps: 1.5,
          maxDownMbps: 18.0,
          crcErrors: 900,
          uptimeHours: 4,
        ),
      );
      expect(diag.score, lessThan(50));
      expect(diag.severity, EventSeverity.error);
      expect(diag.issues.length, greaterThanOrEqualTo(3));
    });
  });

  group('HuaweiDriver', () {
    test('computes deterministic SHA-256 salted password digest', () {
      final h1 = HuaweiDriver.buildPasswordDigest(
        username: 'admin',
        password: 'secret',
        csrfParam: 'param1',
        csrfToken: 'token1',
      );
      final h2 = HuaweiDriver.buildPasswordDigest(
        username: 'admin',
        password: 'secret',
        csrfParam: 'param1',
        csrfToken: 'token1',
      );
      expect(h1, equals(h2));
      expect(h1.length, 64);
    });
  });

  testWidgets('MadarApp renders RTL Arabic dashboard and navigates tabs',
      (tester) async {
    final controller = MadarController(loadPersisted: false);
    // The animated splash decodes embedded images, which never completes in a
    // widget test, so this test starts straight at the shell.
    await tester.pumpWidget(MadarApp(controller: controller, skipIntro: true));
    // The plan ring animates forever, so settle is replaced by a fixed pump.
    await tester.pump(const Duration(milliseconds: 500));

    // The home header carries the wordmark.
    expect(find.byType(MadarLockup), findsWidgets);
    expect(find.text('السرعة الآن'), findsOneWidget);
    expect(find.textContaining('المستهلك'), findsWidgets);

    // The bottom bar is icon-only glass now, so tabs are tapped by icon.
    await tester.tap(find.descendant(
      of: find.byType(GlassBar),
      matching: find.byIcon(Icons.smartphone_rounded),
    ), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('iPhone 15 Pro'), findsWidgets);

    await tester.tap(find.descendant(
      of: find.byType(GlassBar),
      matching: find.byIcon(Icons.wifi_rounded),
    ), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('شبكة 2.4 GHz (تغطية أوسع)'), findsOneWidget);
  });
}
