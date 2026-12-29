import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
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
  const MadarApp({super.key, required this.controller});
  final MadarController controller;
  @override
  State<MadarApp> createState() => _MadarAppState();
}

class _MadarAppState extends State<MadarApp> {
  bool _introDone = false;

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
          // The screens are designed for a phone: on a wide Windows window keep
          // them in a centred column instead of stretching them.
          builder: (context, child) {
            final media = MediaQuery.of(context);
            if (defaultTargetPlatform != TargetPlatform.windows ||
                media.size.width <= 520) {
              return child!;
            }
            return ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Center(
                child: SizedBox(
                  width: 520,
                  child: MediaQuery(
                    data: media.copyWith(size: Size(520, media.size.height)),
                    child: child!,
                  ),
                ),
              ),
            );
          },
          home: !_introDone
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
