import 'package:material_ui/material_ui.dart';

import '../core/own_usage.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';
import '../widgets/device_sheet.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key, required this.controller});

  final MadarController controller;

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  String _filter = 'all';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    final q = _query.trim().toLowerCase();

    final filtered = c.devices.where((d) {
      if (_filter == 'online' && (!d.online || d.blocked)) return false;
      if (_filter == 'blocked' && !d.blocked) return false;
      if (_filter == 'offline' && (d.online || d.blocked)) return false;
      if (_filter == 'unknown' && !d.unknown) return false;
      if (q.isNotEmpty) {
        return d.name.toLowerCase().contains(q) ||
            d.ip.contains(q) ||
            d.mac.toLowerCase().contains(q) ||
            d.vendor.toLowerCase().contains(q);
      }
      return true;
    }).toList()
      // Connected devices first.
      ..sort((a, b) => (b.online ? 1 : 0) - (a.online ? 1 : 0));

    final onlineCount = c.devices.where((d) => d.online && !d.blocked).length;
    final blockedCount = c.devices.where((d) => d.blocked).length;
    final unknownCount = c.devices.where((d) => d.unknown).length;
    final offlineCount = c.devices.where((d) => !d.online && !d.blocked).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث باسم الجهاز أو IP أو MAC...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip('all', 'الكل (${c.devices.length})'),
                      const SizedBox(width: 8),
                      _filterChip('online', 'متصل ($onlineCount)'),
                      const SizedBox(width: 8),
                      _filterChip('offline', 'غير متصل ($offlineCount)'),
                      const SizedBox(width: 8),
                      _filterChip('blocked', 'محظور ($blockedCount)'),
                      const SizedBox(width: 8),
                      _filterChip('unknown', 'غريب ($unknownCount)'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: Text('لا توجد أجهزة مطابقة للبحث الحالي')),
          ),
        for (final d in filtered) ...[
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(c.palette.cardRadius),
              side: BorderSide(
                color: d.unknown && !d.blocked
                    ? MadarColors.error
                    : scheme.outline,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(c.palette.cardRadius),
              onTap: () => openDeviceSheet(context, c, d),
              child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: d.blocked
                              ? scheme.surfaceContainerHighest
                              : d.unknown
                              ? MadarColors.error.withValues(alpha: 0.14)
                              : scheme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          deviceIcon(d.kind),
                          color: d.blocked
                              ? scheme.onSurface.withValues(alpha: 0.45)
                              : d.unknown
                              ? MadarColors.error
                              : scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    d.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (d.blocked) ...[
                                  const SizedBox(width: 6),
                                  _StatusTag(
                                    label: 'محظور',
                                    color: MadarColors.error,
                                  ),
                                ] else if (d.unknown) ...[
                                  const SizedBox(width: 6),
                                  _StatusTag(
                                    label: 'غريب',
                                    color: MadarColors.error,
                                  ),
                                ],
                              ],
                            ),
                            Text(
                              d.online ? d.ip : 'غير متصل',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: scheme.onSurface.withValues(
                                      alpha: 0.65,
                                    ),
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: d.blocked
                              ? scheme.primary
                              : MadarColors.error,
                          side: BorderSide(
                            color: d.blocked
                                ? scheme.primary
                                : MadarColors.error,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: () => toggleBlock(context, c, d),
                        child: Text(d.blocked ? 'سماح' : 'حظر'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          d.mac,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontFamily: 'monospace',
                                color: scheme.onSurface.withValues(alpha: 0.6),
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (c.deviceUsageGB[d.mac] != null)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 10),
                          child: Text(
                            '${c.deviceUsageGB[d.mac]!.toStringAsFixed(2)} جيجا',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        )
                      else if (c.ownUsageApplies(d))
                        c.ownDeviceUsageGB != null
                            ? Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(end: 10),
                                child: Text(
                                  'من الموبايل ${c.ownDeviceUsageGB!.toStringAsFixed(2)} جيجا',
                                  style:
                                      Theme.of(context).textTheme.bodySmall,
                                ),
                              )
                            : TextButton(
                                onPressed: () async {
                                  if (c.ownUsageAccess) {
                                    await c.loadOwnUsage();
                                  } else {
                                    await OwnUsage.openSettings();
                                  }
                                },
                                child: Text(
                                  c.ownUsageAccess
                                      ? 'اقرأ من الموبايل'
                                      : 'اسمح بالوصول',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                              )
                      else if (c.hasDeviceUsageReading)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 10),
                          child: Text(
                            'الراوتر مبيقولش',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        )
                      else if (d.signal > 0)
                        Text('الإشارة ${d.signal}%'),
                      TextButton(
                        onPressed: () => openDeviceSheet(context, c, d),
                        child: const Text('الإعدادات'),
                      ),
                    ],
                  ),
                ],
              ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _filterChip(String id, String label) {
    final selected = _filter == id;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = id),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
