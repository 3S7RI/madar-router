import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';
import '../state/madar_controller.dart';
import '../theme/madar_theme.dart';
import 'action_progress.dart';

IconData deviceIcon(DeviceKind kind) => switch (kind) {
      DeviceKind.phone => Icons.smartphone_rounded,
      DeviceKind.laptop => Icons.laptop_mac_rounded,
      DeviceKind.tv => Icons.tv_rounded,
      DeviceKind.console => Icons.sports_esports_rounded,
      DeviceKind.tablet => Icons.tablet_android_rounded,
      DeviceKind.unknown => Icons.devices_other_rounded,
    };

const _kindNames = {
  DeviceKind.phone: 'موبايل',
  DeviceKind.laptop: 'كمبيوتر',
  DeviceKind.tv: 'شاشة',
  DeviceKind.console: 'ألعاب',
  DeviceKind.tablet: 'تابلت',
  DeviceKind.unknown: 'تاني',
};

Future<bool> toggleBlock(BuildContext context, MadarController c, NetworkDevice d) {
  final block = !d.blocked;
  return runWithProgress(
    context,
    working: block ? 'بنحظر ${d.name} على الراوتر...' : 'بنفك الحظر عن ${d.name}...',
    done: block ? 'تم حظر الجهاز بنجاح' : 'تم فك الحظر بنجاح',
    action: () => c.setDeviceBlocked(d.mac, block),
  );
}

void openDeviceSheet(BuildContext context, MadarController c, NetworkDevice device) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _DeviceSheet(controller: c, mac: device.mac, outer: context),
  );
}

class _DeviceSheet extends StatefulWidget {
  const _DeviceSheet({required this.controller, required this.mac, required this.outer});
  final MadarController controller;
  final String mac;
  final BuildContext outer;

  @override
  State<_DeviceSheet> createState() => _DeviceSheetState();
}

class _DeviceSheetState extends State<_DeviceSheet> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
        text: widget.controller.devices.where((d) => d.mac == widget.mac).firstOrNull?.name ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _delete(NetworkDevice d) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('مسح ${d.name}؟'),
        content: Text(d.blocked || d.limitMbps > 0
            ? 'هيتشال الحظر وتحديد السرعة من الراوتر، ويتمسح من القايمة ويفضل مختفي حتى لو رجع اتصل.'
            : 'هيتمسح من القايمة ويفضل مختفي حتى لو رجع اتصل بالشبكة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('مسح')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final ok = await runWithProgress(
      context,
      working: 'بنمسح ${d.name}...',
      done: 'تم مسح الجهاز بنجاح',
      action: () => widget.controller.deleteDevice(d.mac),
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final d = c.devices.where((x) => x.mac == widget.mac).firstOrNull;
        if (d == null) return const SizedBox.shrink();
        const head = TextStyle(fontWeight: FontWeight.w800, fontSize: 14);
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(deviceIcon(d.kind), size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(d.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                    Text(d.blocked ? 'محظور' : d.online ? 'متصل' : 'غير متصل',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: d.blocked
                                ? MadarColors.error
                                : d.online
                                    ? MadarColors.success
                                    : null)),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: 'اسم الجهاز',
                    suffixIcon: IconButton(
                      tooltip: 'حفظ الاسم',
                      icon: const Icon(Icons.check_rounded),
                      onPressed: () {
                        c.renameDevice(d.mac, _name.text);
                        FocusScope.of(context).unfocus();
                      },
                    ),
                  ),
                  onSubmitted: (v) => c.renameDevice(d.mac, v),
                ),
                const SizedBox(height: 14),
                const Text('نوع الجهاز', style: head),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final e in _kindNames.entries)
                      ChoiceChip(
                        label: Text(e.value),
                        selected: d.kind == e.key,
                        onSelected: (_) => c.setDeviceKind(d.mac, e.key),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('تقليل السرعة', style: head),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final mbps in const [0, 1, 2, 4, 8])
                      ChoiceChip(
                        label: Text(mbps == 0 ? 'بدون حد' : '$mbps ميجا'),
                        selected: d.limitMbps == mbps,
                        onSelected: (_) {
                          if (d.limitMbps == mbps) return;
                          runWithProgress(
                            context,
                            working: 'بنظبط سرعة ${d.name} على الراوتر...',
                            done: mbps == 0 ? 'تم شيل حد السرعة' : 'تم تحديد السرعة بـ $mbps ميجا',
                            action: () => c.setDeviceSpeedLimit(d.mac, mbps),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('IP: ${d.ip.isEmpty ? '—' : d.ip}', textDirection: TextDirection.ltr),
                InkWell(
                  onTap: () => Clipboard.setData(ClipboardData(text: d.mac)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('MAC: ${d.mac}', textDirection: TextDirection.ltr),
                      const SizedBox(width: 6),
                      const Icon(Icons.copy_rounded, size: 15),
                    ],
                  ),
                ),
                if (d.signal > 0) Text('قوة الإشارة: ${d.signal}%'),
                const SizedBox(height: 16),
                if (d.unknown)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => c.renameDevice(d.mac, _name.text),
                      icon: const Icon(Icons.verified_user_outlined),
                      label: const Text('ده جهاز أعرفه'),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: d.blocked ? MadarColors.success : MadarColors.error,
                        foregroundColor: Colors.white),
                    onPressed: () => toggleBlock(context, c, d),
                    icon: Icon(d.blocked ? Icons.lock_open_rounded : Icons.block_rounded),
                    label: Text(d.blocked ? 'فك الحظر' : 'حظر الجهاز'),
                  ),
                ),
                if (!d.online || d.blocked)
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () => _delete(d),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('مسح الجهاز'),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
