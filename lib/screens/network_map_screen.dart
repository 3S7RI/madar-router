import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';
import '../widgets/insight_widgets.dart';
import '../widgets/madar_logo.dart';

/// خريطة الشبكة: الراوتر في النص وكل جهاز حواليه، وقوته على حسب الإشارة.
class NetworkMapScreen extends StatelessWidget {
  const NetworkMapScreen({super.key, required this.controller});

  final MadarController controller;

  static IconData kindIcon(DeviceKind kind) => switch (kind) {
        DeviceKind.phone => Icons.smartphone_rounded,
        DeviceKind.laptop => Icons.laptop_mac_rounded,
        DeviceKind.tv => Icons.tv_rounded,
        DeviceKind.console => Icons.sports_esports_rounded,
        DeviceKind.tablet => Icons.tablet_android_rounded,
        DeviceKind.unknown => Icons.person_search_rounded,
      };

  Color _color(NetworkDevice d) {
    if (d.blocked) return MadarColors.error;
    if (d.unknown) return MadarColors.warning;
    if (!d.online) return controller.palette.muted;
    return controller.palette.primary;
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final p = c.palette;
    final devices = [...c.devices]..sort((a, b) {
        int rank(NetworkDevice d) {
          if (d.blocked) return 2;
          if (d.unknown) return 0;
          return d.online ? 1 : 3;
        }

        return rank(a).compareTo(rank(b));
      });
    final online = devices.where((d) => d.online && !d.blocked).length;
    final blocked = devices.where((d) => d.blocked).length;
    final unknown = devices.where((d) => d.unknown && !d.blocked).length;

    return Scaffold(
      appBar: AppBar(title: const Text('خريطة الشبكة')),
      body: ThemedBackground(
        palette: p,
        child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Row(
          children: [
            Expanded(
              child: SoftPill(
                label: '$online متصل',
                color: p.primary,
                icon: Icons.wifi_rounded,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SoftPill(
                label: '$blocked محظور',
                color: MadarColors.error,
                icon: Icons.block_rounded,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SoftPill(
                label: '$unknown غريب',
                color: MadarColors.warning,
                icon: Icons.person_search_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                SizedBox(
                  height: 400,
                  child: LayoutBuilder(
                    builder: (context, box) => _map(context, devices, box),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Row(
                    children: [
                      _legendDot(p.primary, 'متصل'),
                      const SizedBox(width: 12),
                      _legendDot(MadarColors.warning, 'غريب'),
                      const SizedBox(width: 12),
                      _legendDot(MadarColors.error, 'محظور'),
                      const SizedBox(width: 12),
                      _legendDot(p.muted, 'غير متصل'),
                      const Spacer(),
                      Text(
                        'دوس على أي جهاز للتفاصيل',
                        style: TextStyle(fontSize: 10.5, color: p.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'أجهزة الشبكة',
                  trailing: Text(
                    '${devices.length} جهاز',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: p.muted,
                    ),
                  ),
                ),
                if (devices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'لسه مفيش أجهزة مقروءة من الراوتر.',
                      style: TextStyle(fontSize: 12, color: p.muted),
                    ),
                  ),
                for (final d in devices)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _color(d).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(kindIcon(d.kind), size: 18, color: _color(d)),
                    ),
                    title: Text(
                      d.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                    subtitle: Text(
                      '${d.ip.isEmpty ? d.mac : d.ip} • ${d.vendor}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: p.muted),
                    ),
                    trailing: Text(
                      d.online && !d.blocked ? '${d.signal}%' : '—',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                    onTap: () => _showDevice(context, d),
                  ),
              ],
            ),
          ),
        ),
      ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) => Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 10.5, color: controller.palette.muted),
          ),
        ],
      );

  Widget _map(BuildContext context, List<NetworkDevice> devices, BoxConstraints box) {
    final p = controller.palette;
    final size = Size(box.maxWidth, box.maxHeight);
    final center = Offset(size.width / 2, size.height / 2);
    final shown = devices.take(9).toList();
    final base = math.min(size.width, size.height);
    final positions = <Offset>[];
    for (var i = 0; i < shown.length; i++) {
      final d = shown[i];
      final angle = -math.pi / 2 + 2 * math.pi * i / math.max(1, shown.length);
      final strength = d.signal.clamp(0, 100) / 100;
      final radius = base * 0.34 + (1 - strength) * base * 0.16;
      final raw = center +
          Offset(math.cos(angle) * radius * 1.15, math.sin(angle) * radius * 0.92);
      positions.add(Offset(
        raw.dx.clamp(46.0, size.width - 46.0),
        raw.dy.clamp(34.0, size.height - 34.0),
      ));
    }
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _TopologyPainter(
              center: center,
              nodes: [
                for (var i = 0; i < shown.length; i++)
                  (positions[i], _color(shown[i]), shown[i].online && !shown[i].blocked),
              ],
              routerColor: p.primary,
              gridColor: p.border,
              ringColor: p.cardAlt,
            ),
          ),
        ),
        Positioned(
          left: center.dx - 40,
          top: center.dy - 40,
          child: Column(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(color: p.primary, width: 1.5),
                ),
                child: Icon(Icons.router_rounded, color: p.primary, size: 34),
              ),
              const SizedBox(height: 4),
              Text(
                'الراوتر',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: p.onSurface,
                ),
              ),
            ],
          ),
        ),
        for (var i = 0; i < shown.length; i++)
          Positioned(
            left: positions[i].dx - 38,
            top: positions[i].dy - 30,
            child: GestureDetector(
              onTap: () => _showDevice(context, shown[i]),
              child: SizedBox(
                width: 76,
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _color(shown[i]).withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(color: _color(shown[i]), width: 1.4),
                      ),
                      child: Icon(
                        kindIcon(shown[i].kind),
                        size: 21,
                        color: _color(shown[i]),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      shown[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: p.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (devices.length > shown.length)
          Positioned(
            right: 10,
            bottom: 8,
            child: SoftPill(
              label: '+${devices.length - shown.length} كمان',
              color: p.primary,
            ),
          ),
      ],
    );
  }

  void _showDevice(BuildContext context, NetworkDevice d) {
    final c = controller;
    final p = c.palette;
    final member = c.memberById(d.memberId);
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                child: Text(
                  label,
                  style: TextStyle(fontSize: 12, color: p.muted),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _color(d).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(kindIcon(d.kind), color: _color(d)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        Text(
                          d.vendor,
                          style: TextStyle(fontSize: 11.5, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  SoftPill(
                    label: d.blocked
                        ? 'محظور'
                        : d.unknown
                            ? 'غريب'
                            : d.online
                                ? 'متصل'
                                : 'غير متصل',
                    color: _color(d),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              row('IP', d.ip.isEmpty ? '—' : d.ip),
              row('MAC', d.mac),
              row('الإشارة', d.online ? '${d.signal}%' : '—'),
              row('السرعة الآن',
                  d.online ? '${d.effectiveDownMbps.toStringAsFixed(1)} Mbps' : '—'),
              row('الاستهلاك', '${d.usedGB.toStringAsFixed(1)} جيجا'),
              row('العضو', member?.name ?? 'غير مربوط'),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        d.blocked ? p.primary : MadarColors.error,
                    foregroundColor: d.blocked ? null : Colors.white,
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final err = await c.setDeviceBlocked(d.mac, !d.blocked);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          err ??
                              (d.blocked
                                  ? 'تم فك الحظر عن ${d.name}'
                                  : 'تم حظر ${d.name}'),
                        ),
                      ),
                    );
                  },
                  icon: Icon(
                      d.blocked ? Icons.lock_open_rounded : Icons.block_rounded),
                  label: Text(d.blocked ? 'فك الحظر' : 'حظر من الشبكة'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopologyPainter extends CustomPainter {
  _TopologyPainter({
    required this.center,
    required this.nodes,
    required this.routerColor,
    required this.gridColor,
    required this.ringColor,
  });

  final Offset center;
  final List<(Offset, Color, bool)> nodes;
  final Color routerColor;
  final Color gridColor;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ringColor.withValues(alpha: 0.55);
    canvas.drawCircle(center, 78, ring);
    canvas.drawCircle(center, 130, ring);

    final dashed = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = gridColor.withValues(alpha: 0.5);
    canvas.drawCircle(center, 185, dashed);

    for (final n in nodes) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = n.$3 ? 1.8 : 1.1
        ..strokeCap = StrokeCap.round
        ..color = n.$2.withValues(alpha: n.$3 ? 0.75 : 0.35);
      canvas.drawLine(center, n.$1, paint);
      canvas.drawCircle(
        n.$1,
        4,
        Paint()..color = n.$2.withValues(alpha: 0.9),
      );
    }

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = routerColor.withValues(alpha: 0.10);
    canvas.drawCircle(center, 40, glow);
  }

  @override
  bool shouldRepaint(covariant _TopologyPainter old) =>
      old.nodes.length != nodes.length || old.center != center;
}
