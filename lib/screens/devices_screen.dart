import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key, required this.controller});

  final MadarController controller;

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  String _filter = 'all';
  String _query = '';

  IconData _kindIcon(DeviceKind kind) => switch (kind) {
    DeviceKind.phone => Icons.smartphone_rounded,
    DeviceKind.laptop => Icons.laptop_mac_rounded,
    DeviceKind.tv => Icons.tv_rounded,
    DeviceKind.console => Icons.sports_esports_rounded,
    DeviceKind.tablet => Icons.tablet_android_rounded,
    DeviceKind.unknown => Icons.warning_amber_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    final q = _query.trim().toLowerCase();

    final filtered = c.devices.where((d) {
      if (_filter == 'online' && (!d.online || d.blocked)) return false;
      if (_filter == 'blocked' && !d.blocked) return false;
      if (_filter == 'unknown' && !d.unknown) return false;
      if (q.isNotEmpty) {
        return d.name.toLowerCase().contains(q) ||
            d.ip.contains(q) ||
            d.mac.toLowerCase().contains(q) ||
            d.vendor.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final onlineCount = c.devices.where((d) => d.online && !d.blocked).length;
    final blockedCount = c.devices.where((d) => d.blocked).length;
    final unknownCount = c.devices.where((d) => d.unknown).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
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
                          _kindIcon(d.kind),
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
                              '${d.vendor} • ${d.ip}',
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
                        onPressed: () {
                          c.setDeviceBlocked(d.mac, !d.blocked);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                d.blocked
                                    ? 'تم حظر ${d.name}'
                                    : 'تم السماح لـ ${d.name}',
                              ),
                            ),
                          );
                        },
                        child: Text(d.blocked ? 'سماح' : 'حظر'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _MiniMetric(
                          label: 'السرعة',
                          value:
                              '${d.effectiveDownMbps.toStringAsFixed(1)} Mbps',
                        ),
                        _MiniMetric(
                          label: 'الاستهلاك',
                          value: '${d.usedGB.toStringAsFixed(1)} GB',
                        ),
                        _MiniMetric(label: 'الإشارة', value: '${d.signal}%'),
                      ],
                    ),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          c.memberById(d.memberId)?.name ?? 'بدون عضو',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openDeviceSheet(context, d),
                        child: const Text('تحكم'),
                      ),
                    ],
                  ),
                ],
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

  void _openDeviceSheet(BuildContext context, NetworkDevice d) {
    final c = widget.controller;
    final nameCtrl = TextEditingController(text: d.name);
    var selectedMember = d.memberId ?? '';
    var limitMbps = d.limitMbps.toDouble();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'تحكم في جهاز ${d.name}',
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم الجهاز'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: c.members.any((m) => m.id == selectedMember)
                      ? selectedMember
                      : '',
                  decoration: const InputDecoration(labelText: 'تعيين لعضو'),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('بدون تعيين'),
                    ),
                    for (final m in c.members)
                      DropdownMenuItem(value: m.id, child: Text(m.name)),
                  ],
                  onChanged: (v) =>
                      setSheetState(() => selectedMember = v ?? ''),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الحد الأقصى للسرعة'),
                    Text(
                      limitMbps == 0 ? 'بلا حد' : '${limitMbps.round()} Mbps',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(ctx).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: limitMbps,
                  min: 0,
                  max: 30,
                  divisions: 30,
                  onChanged: (v) => setSheetState(() => limitMbps = v),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('إلغاء'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        c.updateDevice(
                          mac: d.mac,
                          name: nameCtrl.text.trim().isEmpty
                              ? d.name
                              : nameCtrl.text.trim(),
                          memberId: selectedMember,
                          limitMbps: limitMbps.round(),
                        );
                        Navigator.pop(ctx);
                      },
                      child: const Text('حفظ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: scheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ],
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
