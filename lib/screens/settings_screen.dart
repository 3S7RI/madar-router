import 'package:material_ui/material_ui.dart';

import '../state/madar_controller.dart';
import '../core/app_strings.dart';
import '../theme/madar_themes.dart';
import '../widgets/madar_logo.dart';
import '../widgets/theme_layouts.dart';

/// Settings page: link to the themes page, general, router and data.
/// The app icon and the name «مدَار» stay fixed in every theme.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});
  final MadarController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    final s = S(c.language);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Row(
          children: [
            const MadarLogo(size: 52, radius: 14),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'مدَار',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
                ),
                Text(
                  s.tagline,
                  style: TextStyle(
                    color: scheme.onSurface.withValues(alpha: 0.65),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 22),
        Card(
          child: ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('الثيمات'),
            subtitle: Text(c.palette.name),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => ThemesScreen(controller: c)),
            ),
          ),
        ),
        const SizedBox(height: 22),
        _sectionTitle(context, s.general),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.language_rounded),
                title: Text(s.language),
                trailing: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'ar', label: Text('العربية')),
                    ButtonSegment(value: 'en', label: Text('English')),
                  ],
                  selected: {c.language},
                  onSelectionChanged: (v) => c.setLanguage(v.first),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: Text(s.darkMode),
                subtitle: Text(c.palette.name),
                value: c.isDarkMode,
                onChanged: (_) => c.toggleTheme(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: Text(s.notifications),
                value: c.notificationsEnabled,
                onChanged: c.setNotifications,
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.shield_outlined),
                title: Text(s.intruderAlerts),
                subtitle: Text(s.intruderSub),
                value: c.intruderAlertsEnabled,
                onChanged: c.setIntruderAlerts,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _sectionTitle(context, s.router),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.router_outlined),
                title: Text(s.currentRouter),
                subtitle: Text('${c.routerModel} • ${c.routerHost}'),
                trailing: Text(c.currentDriverMeta.vendor),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded),
                title: Text(s.reboot),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => _confirmReboot(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _sectionTitle(context, s.data),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: Text(s.backup),
                subtitle: const Text('تصدير إعدادات مدَار كاملة'),
                onTap: () {
                  c.exportBackupJson();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم إنشاء النسخة الاحتياطية')),
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: scheme.error,
                ),
                title: Text(
                  'إعادة تعيين التطبيق',
                  style: TextStyle(color: scheme.error),
                ),
                onTap: () => _confirmReset(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'مدَار • الإصدار 1.0.0',
            style: TextStyle(
              color: scheme.onSurface.withValues(alpha: 0.55),
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
    );
  }

  void _confirmReboot(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة تشغيل الراوتر؟'),
        content: const Text(
          'سيتم فصل الإنترنت لمدة 45 ثانية تقريباً ثم يعود تلقائياً.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('لسه مش مدعوم، اعمله من صفحة الراوتر')),
              );
            },
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة تعيين التطبيق؟'),
        content: const Text('سيتم مسح الإعدادات الحالية والرجوع للافتراضي.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () async {
              await controller.resetAll();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('إعادة تعيين'),
          ),
        ],
      ),
    );
  }
}

/// Each card is a miniature of the design it applies.
class ThemesScreen extends StatelessWidget {
  const ThemesScreen({super.key, required this.controller});
  final MadarController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => ThemedBackground(
        palette: controller.palette,
        child: Scaffold(
          appBar: AppBar(title: const Text('الثيمات')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: GridView.count(
                crossAxisCount: 3,
                padding: const EdgeInsets.all(12),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.72,
                children: [
                  for (final p in MadarPalettes.all)
                    _ThemeCard(
                      palette: p,
                      selected: controller.themeId == p.id,
                      onTap: () => controller.setTheme(p.id),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.palette, required this.selected, required this.onTap});

  final MadarPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final radius = BorderRadius.circular(p.cardRadius / 2);
    Widget block(double height) => Container(
          height: height,
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(p.cardRadius / 4),
            border: Border.all(color: p.border),
          ),
        );
    return InkWell(
      onTap: onTap,
      borderRadius: radius,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: radius,
          border: Border.all(color: selected ? p.primary : p.border, width: selected ? 3 : 1),
        ),
        child: Column(
          children: [
            Expanded(
              child: FittedBox(
                child: ThemeGauge(
                  layout: layoutOf(p.id),
                  fraction: 0.65,
                  color: p.primary,
                  track: p.cardAlt,
                  size: 80,
                ),
              ),
            ),
            const SizedBox(height: 6),
            block(14),
            const SizedBox(height: 4),
            Row(children: [
              Expanded(child: block(12)),
              const SizedBox(width: 4),
              Expanded(child: block(12)),
            ]),
            const SizedBox(height: 6),
            Text(
              p.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.onSurface, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
