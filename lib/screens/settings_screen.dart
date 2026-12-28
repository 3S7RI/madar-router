import 'package:material_ui/material_ui.dart';

import '../state/madar_controller.dart';
import '../core/app_strings.dart';
import '../theme/madar_themes.dart';
import '../widgets/madar_logo.dart';

/// Settings page: appearance (10 themes), general, router and data.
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
        _sectionTitle(context, s.appearance),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: MadarPalettes.all.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, i) {
            final p = MadarPalettes.all[i];
            final selected = c.themeId == p.id;
            return _ThemePreviewCard(
              palette: p,
              selected: selected,
              onTap: () => c.setTheme(p.id),
            );
          },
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
              controller.triggerRebootLog();
              Navigator.pop(ctx);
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

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final MadarPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(p.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: BorderRadius.circular(p.cardRadius),
          border: Border.all(
            color: selected ? p.primary : p.border,
            width: selected ? 2.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.home_rounded, color: p.primary, size: 18),
                const SizedBox(width: 6),
                Text(
                  'مدَار',
                  style: TextStyle(
                    color: p.onSurface,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                if (selected)
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: p.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(p.cardRadius),
                border: Border.all(color: p.border, width: p.borderWidth),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: CircularProgressIndicator(
                      value: 0.68,
                      strokeWidth: p.gaugeWidth / 2,
                      color: p.primary,
                      backgroundColor: p.cardAlt,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '142 جيجا',
                          style: TextStyle(
                            color: p.onSurface,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: 0.72,
                          minHeight: 5,
                          borderRadius: BorderRadius.circular(4),
                          color: p.primary,
                          backgroundColor: p.cardAlt,
                        ),
                        const SizedBox(height: 5),
                        LinearProgressIndicator(
                          value: 0.45,
                          minHeight: 5,
                          borderRadius: BorderRadius.circular(4),
                          color: p.secondary,
                          backgroundColor: p.cardAlt,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Text(
              '${p.name} • ${p.shapeName}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
