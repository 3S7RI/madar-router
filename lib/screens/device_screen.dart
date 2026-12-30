import 'package:material_ui/material_ui.dart';

import '../state/madar_controller.dart';
import '../widgets/device_sheet.dart';

/// One device, with what the router actually says about it and the controls
/// the router actually accepts. Nothing here is guessed: a field the router
/// does not report says so, and a control the router cannot perform is absent.
class DeviceScreen extends StatelessWidget {
  const DeviceScreen({
    super.key,
    required this.controller,
    required this.mac,
  });

  final MadarController controller;
  final String mac;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final d = c.devices.where((x) => x.mac == mac).firstOrNull;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('جهاز')),
        body: const Center(child: Text('الجهاز مش موجود في آخر قراءة')),
      );
    }

    final usedGB = c.deviceUsageGB[mac];
    final since = c.usageWatchingSince;
    final canLimit = c.currentDriverMeta.capabilities.perDeviceSpeedLimit;

    return Scaffold(
      appBar: AppBar(title: Text(d.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(deviceIcon(d.kind), size: 34),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          d.online ? 'متصل دلوقتي' : 'مش متصل',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: d.online ? Colors.green : Colors.grey,
                          ),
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
            child: Column(
              children: [
                _row('الاسم', d.name),
                _row('العنوان', d.ip.isEmpty ? 'الراوتر مبيقولش' : d.ip),
                _row('العنوان الفيزيائي', d.mac),
                _row(
                  'متصل من',
                  d.connectedSince == null
                      ? 'الراوتر مبيقولش'
                      : _when(d.connectedSince!),
                ),
                _row(
                  'الاستهلاك من وقت المراقبة',
                  !c.hasDeviceUsageReading
                      ? 'الراوتر مبيقولش استهلاك كل جهاز'
                      : usedGB == null
                          ? 'مفيش استهلاك مسجّل للجهاز ده'
                          : '${usedGB.toStringAsFixed(2)} جيجا',
                ),
                _row(
                  'بدأ العد',
                  since == null ? 'لسه ما بدأش' : _when(since),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(d.blocked ? Icons.lock_open_rounded : Icons.block_rounded),
                  title: Text(
                    d.blocked ? 'افتح النت للجهاز' : 'اقفل النت عن الجهاز',
                  ),
                  subtitle: const Text('بيتنفذ على الراوتر نفسه'),
                  onTap: () async {
                    await toggleBlock(context, c, d);
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
                if (canLimit) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.speed_rounded),
                    title: const Text('تحديد السرعة'),
                    subtitle: const Text('الراوتر ده بيدعمها'),
                    onTap: () => openDeviceSheet(context, c, d),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'الاستهلاك بيتجمع من عدّاد الراوتر من وقت ما مدار بدأ يراقب الجهاز. '
            'الراوتر مش بيحفظ تاريخ، فمفيش رقم للشهر كله.',
            style: TextStyle(fontSize: 11.5, height: 1.5, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _when(DateTime t) =>
      '${_two(t.day)}/${_two(t.month)} ${_two(t.hour)}:${_two(t.minute)}';

  static Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 13)),
            ),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
}
