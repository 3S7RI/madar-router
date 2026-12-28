import 'package:material_ui/material_ui.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';
import 'dashboard_screen.dart';
import 'devices_screen.dart';
import 'members_screen.dart';
import 'network_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});
  final MadarController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  int _networkSubTab = 0;

  void _navigate(int tabIndex, {int? networkSubTab}) {
    setState(() {
      _tabIndex = tabIndex;
      if (networkSubTab != null) _networkSubTab = networkSubTab;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    final intrudersCount = c.intruders.length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: scheme.outline),
              ),
              child: Icon(Icons.radar_rounded, color: scheme.primary, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text(
                        'مدَار',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: MadarColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          c.driverId == 'simulator' ? 'وضع المحاكي' : 'متصل',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: MadarColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${c.routerModel} • ${c.routerHost}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface.withValues(alpha: 0.65),
                          fontSize: 11.5,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'محاكاة استهلاك فوري',
            onPressed: () {
              c.simulateTrafficBurst();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('تم تحديث القراءة الحية (+0.6 GB)')),
              );
            },
            icon: const Icon(Icons.bolt_rounded),
          ),
          IconButton(
            tooltip: 'تبديل الوضع الليلي / النهاري',
            onPressed: c.toggleTheme,
            icon: Icon(
              c.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'إعادة تشغيل الراوتر',
            onPressed: () => _showRebootDialog(context),
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          DashboardScreen(controller: c, onNavigate: _navigate),
          MembersScreen(controller: c),
          DevicesScreen(controller: c),
          NetworkScreen(
            controller: c,
            subTab: _networkSubTab,
            onSubTabChanged: (i) => setState(() => _networkSubTab = i),
          ),
          SettingsScreen(controller: c),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'الرئيسية',
          ),
          const NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'الأعضاء',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: intrudersCount > 0,
              label: Text('$intrudersCount'),
              child: const Icon(Icons.devices_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: intrudersCount > 0,
              label: Text('$intrudersCount'),
              child: const Icon(Icons.devices_rounded),
            ),
            label: 'الأجهزة',
          ),
          const NavigationDestination(
            icon: Icon(Icons.wifi_outlined),
            selectedIcon: Icon(Icons.wifi_rounded),
            label: 'الشبكة',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }

  void _showRebootDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة تشغيل الراوتر؟'),
        content: const Text(
          'سيتم فصل الإنترنت لمدة 45 ثانية تقريباً ثم يعود تلقائياً بنفس الإعدادات الحالية.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MadarColors.warning,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              widget.controller.triggerRebootLog();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('جاري إعادة تشغيل الراوتر...')),
              );
            },
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
  }
}
