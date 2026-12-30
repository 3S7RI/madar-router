import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../state/madar_controller.dart';
import '../core/app_strings.dart';
import '../theme/madar_theme.dart';
import '../widgets/glass.dart';
import '../widgets/madar_logo.dart';
import '../widgets/update_banner.dart';
import 'activity_screen.dart';
import 'analytics_screen.dart';
import 'dashboard_screen.dart';
import 'devices_screen.dart';
import 'network_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});
  final MadarController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tabIndex = 0;
  int _networkSubTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // A tab that comes back into view reads the router and WE again.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(widget.controller.refreshOnFocus()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.controller.refreshOnFocus());
    }
  }

  void _navigate(int tabIndex, {int? networkSubTab}) {
    setState(() {
      // 0 الرئيسية • 1 الأجهزة • 2 الشبكة • 3 التقارير • 4 الإعدادات
      _tabIndex = tabIndex.clamp(0, 4);
      if (networkSubTab != null) _networkSubTab = networkSubTab;
    });
    unawaited(widget.controller.refreshOnFocus());
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    final intrudersCount = c.intruders.length;
    final s = S(c.language);
    // Desktop windows get a side menu; phones keep the bottom bar.
    final wide = MediaQuery.sizeOf(context).width >= 900;
    Widget devicesIcon(IconData icon) => Badge(
          isLabelVisible: intrudersCount > 0,
          label: Text('$intrudersCount'),
          child: Icon(icon),
        );
    final tabs = [
      (Icons.home_outlined, Icons.home_rounded, s.home),
      (Icons.devices_outlined, Icons.devices_rounded, s.devices),
      (Icons.wifi_outlined, Icons.wifi_rounded, s.network),
      (
        Icons.insights_outlined,
        Icons.insights_rounded,
        s.t('التقارير', 'Reports'),
      ),
      (Icons.settings_outlined, Icons.settings_rounded, s.settings),
    ];
    Widget icon(int i, IconData data) =>
        i == 1 ? devicesIcon(data) : Icon(data);
    Widget capped(Widget child, [double width = 860]) => Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: child,
          ),
        );
    final pages = IndexedStack(
      index: _tabIndex,
      children: [
        capped(DashboardScreen(controller: c, onNavigate: _navigate), 1200),
        capped(DevicesScreen(controller: c)),
        capped(NetworkScreen(
          controller: c,
          subTab: _networkSubTab,
          onSubTabChanged: (i) => setState(() => _networkSubTab = i),
        )),
        capped(AnalyticsScreen(controller: c)),
        capped(SettingsScreen(controller: c)),
      ],
    );

    final body = wide
        ? Row(
            children: [
              NavigationRail(
                backgroundColor: Colors.transparent,
                extended: true,
                minExtendedWidth: 200,
                selectedIndex: _tabIndex,
                onDestinationSelected: _navigate,
                destinations: [
                  for (var i = 0; i < tabs.length; i++)
                    NavigationRailDestination(
                      icon: icon(i, tabs[i].$1),
                      selectedIcon: icon(i, tabs[i].$2),
                      label: Text(tabs[i].$3),
                    ),
                ],
              ),
              VerticalDivider(
                width: 1,
                color: c.style.ink.withValues(alpha: 0.12),
              ),
              Expanded(child: pages),
            ],
          )
        : pages;
    final content = GlassGround(
      style: c.style,
      child: Column(
        children: [
          const UpdateBanner(),
          Expanded(child: body),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 76,
        titleSpacing: 16,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: c.style.isDark
                    ? Colors.black.withValues(alpha: 0.30)
                    : Colors.white.withValues(alpha: 0.55),
                border: Border(
                  bottom: BorderSide(
                    color: c.style.ink.withValues(alpha: 0.10),
                    width: 0.8,
                  ),
                ),
              ),
            ),
          ),
        ),
        title: Row(
          children: [
            const MadarLogo(size: 36, radius: 10),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'مدَار',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: MadarColors.success.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            c.loginFailed
                                ? 'مش متصل'
                                : c.lastReadAt != null
                                ? s.connected
                                : 'جاري القراءة',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: MadarColors.success,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          c.routerModel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c.routerHost,
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface.withValues(alpha: 0.6),
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'الوضع الليلي / النهاري',
            visualDensity: VisualDensity.compact,
            onPressed: c.toggleTheme,
            icon: Icon(
              c.isDarkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              size: 20,
            ),
          ),
          IconButton(
            tooltip: 'مركز النشاط',
            visualDensity: VisualDensity.compact,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ActivityScreen(controller: c),
              ),
            ),
            icon: Badge(
              isLabelVisible: intrudersCount > 0,
              label: Text('$intrudersCount'),
              child: const Icon(Icons.notifications_none_rounded, size: 20),
            ),
          ),
          IconButton(
            tooltip: 'تحديث القراءة',
            visualDensity: VisualDensity.compact,
            onPressed: c.isRefreshing
                ? null
                : () async {
                    unawaited(c.refreshWe());
                    final ok = await c.refreshRouterData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'تم تحديث القراءة من الراوتر'
                                : (c.routerError ?? 'تعذر قراءة الراوتر'),
                          ),
                        ),
                      );
                    }
                  },
            icon: c.isRefreshing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
      body: content,
      extendBody: true,
      bottomNavigationBar: wide
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: GlassBar(
                style: c.style,
                items: const [
                  Icons.home_rounded,
                  Icons.smartphone_rounded,
                  Icons.wifi_rounded,
                  Icons.insights_rounded,
                  Icons.tune_rounded,
                ],
                active: _tabIndex,
                onTap: _navigate,
                badges: {if (intrudersCount > 0) 1: intrudersCount},
              ),
            ),
    );
  }


}
