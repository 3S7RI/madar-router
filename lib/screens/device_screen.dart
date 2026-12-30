import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';
import '../state/madar_controller.dart';
import '../widgets/device_sheet.dart';

/// One device, with what the router actually says about it and the controls
/// the router actually accepts. Nothing here is guessed: a field the router
/// does not report says so, and a control the router cannot perform is absent.
class DeviceScreen extends StatefulWidget {
  const DeviceScreen({
    super.key,
    required this.controller,
    required this.mac,
  });

  final MadarController controller;
  final String mac;

  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  List<(String, DateTime?)>? _activity;

  @override
  void initState() {
    super.initState();
    widget.controller.deviceActivity(widget.mac).then((v) {
      if (mounted) setState(() => _activity = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final mac = widget.mac;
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
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _kindColor(d.kind).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      deviceIcon(d.kind),
                      size: 28,
                      color: _kindColor(d.kind),
                    ),
                  ),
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
                          '${_kindName(d.kind)} • ${d.online ? 'متصل دلوقتي' : 'مش متصل'}',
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
                if (d.hasRate)
                  _row('السرعة دلوقتي', '${d.downMbps.toStringAsFixed(1)} ميجا'),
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
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'نشاط الجهاز',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (_activity == null)
                    const Text(
                      'بنقرأ من الراوتر...',
                      style: TextStyle(fontSize: 12.5),
                    )
                  else if (_activity!.isEmpty)
                    const Text(
                      'الراوتر مش بيسجّل اللي الجهاز بيعمله، فمفيش قايمة مواقع هنا. '
                      'المتاح من الراوتر: وقت الاتصال، الاستهلاك، والسرعة.',
                      style: TextStyle(fontSize: 12, height: 1.5),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final e in _activity!.take(40))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    e.$1,
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                if (e.$2 != null)
                                  Text(
                                    _when(e.$2!),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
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

  static String _kindName(DeviceKind k) => switch (k) {
        DeviceKind.phone => 'موبايل',
        DeviceKind.laptop => 'كمبيوتر',
        DeviceKind.tv => 'شاشة',
        DeviceKind.console => 'ألعاب',
        DeviceKind.tablet => 'تابلت',
        DeviceKind.unknown => 'جهاز',
      };

  static Color _kindColor(DeviceKind k) => switch (k) {
        DeviceKind.phone => const Color(0xFF3B82F6),
        DeviceKind.laptop => const Color(0xFF8B5CF6),
        DeviceKind.tv => const Color(0xFFF59E0B),
        DeviceKind.console => const Color(0xFF10B981),
        DeviceKind.tablet => const Color(0xFF06B6D4),
        DeviceKind.unknown => const Color(0xFF94A3B8),
      };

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
