import 'package:material_ui/material_ui.dart';

import '../state/madar_controller.dart';
import '../core/app_strings.dart';
import '../theme/madar_styles.dart';
import '../widgets/glass.dart';
import '../widgets/madar_lockup.dart';
import '../services/updater.dart';
import 'support_screen.dart';
import 'update_screen.dart';

/// Settings page: link to the themes page, general, router and data.
/// The app icon and the name «مدَار» stay fixed in every theme.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});
  final MadarController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    Updater.currentVersion().then((v) {
      if (mounted) setState(() => _version = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    final s = S(c.language);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MadarLockup(width: 132, color: scheme.onSurface),
                const SizedBox(height: 4),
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
        Card(
          child: ListTile(
            leading: const Icon(Icons.favorite_outline_rounded),
            title: Text(s.t('ادعم المطور', 'Support the developer')),
            subtitle: Text(
              s.t('لو التطبيق عجبك، تقدر تدعم تطويره', 'If you like it, you can support it'),
            ),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => SupportScreen(controller: c)),
            ),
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
              _UpdateTile(controller: widget.controller),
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
            _version.isEmpty
                ? 'مدَار'
                : 'مدَار • الإصدار $_version',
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
              await widget.controller.resetAll();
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
      builder: (context, _) {
        final current = controller.style;
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            foregroundColor: current.ink,
            title: Text('الثيمات', style: TextStyle(color: current.ink)),
          ),
          body: GlassGround(
            style: current,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: GridView.count(
                  crossAxisCount: 2,
                  padding: const EdgeInsets.fromLTRB(16, 92, 16, 24),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.92,
                  children: [
                    for (final s in MadarStyles.all)
                      _StyleCard(
                        style: s,
                        selected: controller.themeId == s.id,
                        onTap: () => controller.setTheme(s.id),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StyleCard extends StatelessWidget {
  const _StyleCard({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final MadarStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = style;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(s.glassRadius),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [s.groundTop, s.groundBottom],
          ),
          borderRadius: BorderRadius.circular(s.glassRadius),
          border: Border.all(
            color: selected ? s.accent : s.ink.withValues(alpha: 0.18),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: LiquidOrb(
                  style: s,
                  fraction: 0.64,
                  used: 128,
                  plan: 200,
                  size: 64,
                  showLabels: false,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: s.ink,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 16, color: s.accent),
              ],
            ),
            const SizedBox(height: 2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                s.tagline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: s.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// "Check for updates" in Settings: a manual pull for the same release the
/// banner watches.
class _UpdateTile extends StatefulWidget {
  const _UpdateTile({required this.controller});
  final MadarController controller;

  @override
  State<_UpdateTile> createState() => _UpdateTileState();
}

class _UpdateTileState extends State<_UpdateTile> {
  bool _busy = false;

  Future<void> _press() async {
    if (_busy) return;
    setState(() => _busy = true);
    final u = await Updater.check(force: true);
    if (!mounted) return;
    setState(() => _busy = false);
    if (u == null) {
      await _showLatest();
      return;
    }
    // The same screen the banner opens, so both start the same flow.
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => UpdateScreen(controller: widget.controller, update: u),
      ),
    );
  }

  /// Nothing to install: a deliberate state in the app's own language, not a
  /// toast. It says which version is installed and closes quietly.
  Future<void> _showLatest() {
    final style = widget.controller.style;
    final s = S(widget.controller.language);
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.32),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
        child: Glass(
          style: style,
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: style.accent.withValues(alpha: 0.16),
                  border: Border.all(
                    color: style.accent.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(Icons.done_all_rounded,
                    size: 30, color: style.accent),
              ),
              const SizedBox(height: 16),
              Text(
                s.t('أنت على أحدث إصدار من مدار',
                    'You are on the latest Madar'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: style.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${s.t('الإصدار', 'Version')} ${Updater.build}',
                style: TextStyle(
                  fontSize: 13,
                  color: style.ink.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.t('مفيش تحديث نازل دلوقتي. أول ما ينزل، هتلاقيه هنا.',
                    'Nothing newer is out right now. When it lands, it shows up here.'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: style.ink.withValues(alpha: 0.62),
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(s.t('تمام', 'Close')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.controller.language);
    return ListTile(
      leading: const Icon(Icons.system_update_alt_rounded),
      title: const Text('تحديث التطبيق'),
      subtitle: Text(s.t('بيدور على أحدث إصدار وينزّله',
          'Checks for a newer build and installs it')),
      trailing: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.chevron_left_rounded),
      onTap: _busy ? null : _press,
    );
  }
}
