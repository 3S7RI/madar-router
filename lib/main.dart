import 'package:material_ui/material_ui.dart';

import 'core/license_gate.dart';
import 'screens/home_shell.dart';
import 'screens/license_blocked_screen.dart';
import 'screens/madar_splash.dart';
import 'screens/onboarding_screen.dart';
import 'state/madar_controller.dart';
import 'theme/madar_theme.dart';
import 'widgets/madar_logo.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MadarApp(controller: MadarController()));
}

class MadarApp extends StatefulWidget {
  const MadarApp({super.key, required this.controller, this.skipIntro = false});
  final MadarController controller;

  /// Skips the animated splash (used by widget tests and previews).
  final bool skipIntro;
  @override
  State<MadarApp> createState() => _MadarAppState();
}

class _MadarAppState extends State<MadarApp> with WidgetsBindingObserver {
  bool _introDone = false;

  /// Null until the authenticity check answers. While it is null the app runs
  /// normally: a check that has not answered yet is never a reason to stop.
  LicenseVerdict? _license;

  @override
  void initState() {
    super.initState();
    _introDone = widget.skipIntro;
    WidgetsBinding.instance.addObserver(this);
    // Runs beside the intro. It can only take the app away when the endpoint
    // positively says this copy is not ours; every failure path allows it.
    LicenseGate().check().then((v) {
      if (mounted && v == LicenseVerdict.blocked) {
        setState(() => _license = v);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back from the background: the router session and the live reads
  /// are rebuilt, so the speed card measures again instead of staying dead.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'مدَار — إدارة الواي فاي والجيجات',
          debugShowCheckedModeBanner: false,
          locale: Locale(controller.language),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: MadarThemePalette.fromPalette(controller.palette),
          home: _license == LicenseVerdict.blocked
              ? const LicenseBlockedScreen()
              : !_introDone
              ? MadarSplash(onFinished: () => setState(() => _introDone = true))
              : !controller.loaded
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : controller.registered
              ? ThemedBackground(
                  palette: controller.palette,
                  child: HomeShell(controller: controller),
                )
              : OnboardingScreen(controller: controller),
        );
      },
    );
  }
}
