import 'package:material_ui/material_ui.dart';
import 'screens/home_shell.dart';
import 'state/madar_controller.dart';
import 'theme/madar_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MadarApp(controller: MadarController()));
}

class MadarApp extends StatelessWidget {
  const MadarApp({super.key, required this.controller});

  final MadarController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'مَدار — إدارة الواي فاي والجيجات',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: controller.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          theme: MadarTheme.light(),
          darkTheme: MadarTheme.dark(),
          home: HomeShell(controller: controller),
        );
      },
    );
  }
}
