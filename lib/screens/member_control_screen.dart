import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../models/network_models.dart';
import '../state/madar_controller.dart';

/// Per-person quota + control interface.
class MemberControlScreen extends StatefulWidget {
  const MemberControlScreen({
    super.key,
    required this.controller,
    required this.memberId,
  });
  final MadarController controller;
  final String memberId;
  @override
  State<MemberControlScreen> createState() => _MemberControlScreenState();
}

class _MemberControlScreenState extends State<MemberControlScreen> {
  late double _monthly;
  late double _daily;
  late QuotaAction _action;
  late bool _paused;

  @override
  void initState() {
    super.initState();
    final m = widget.controller.memberById(widget.memberId)!;
    _monthly = m.monthlyGB;
    _daily = m.dailyGB;
    _action = m.action;
    _paused = m.paused;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = S(c.language);
    final m = c.memberById(widget.memberId);
    if (m == null) {
      return Scaffold(
        body: Center(child: Text(s.t('العضو مش موجود', 'Member not found'))),
      );
    }
    final devices = c.devices.where((d) => d.memberId == m.id).toList();
    return Scaffold(
      appBar: AppBar(title: Text('${s.memberControl} • ${m.name}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Color(m.colorValue),
                        child: Text(
                          m.name.isEmpty ? '?' : m.name.substring(0, 1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                            Text(
                              '${m.role} • ${devices.length} ${s.t('أجهزة', 'devices')}',
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${m.usedGB.toStringAsFixed(1)} / ${_monthly.toStringAsFixed(0)} GB',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: _monthly <= 0
                        ? 0
                        : (m.usedGB / _monthly).clamp(0.0, 1.0),
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${s.t('الحصة الشهرية', 'Monthly quota')}: ${_monthly.toStringAsFixed(0)} GB',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    value: _monthly.clamp(1, 500),
                    min: 1,
                    max: 500,
                    divisions: 499,
                    onChanged: (v) => setState(() => _monthly = v),
                  ),
                  Text(
                    '${s.t('الحصة اليومية', 'Daily quota')}: ${_daily.toStringAsFixed(1)} GB',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    value: _daily.clamp(0.1, 20),
                    min: 0.1,
                    max: 20,
                    divisions: 199,
                    onChanged: (v) => setState(() => _daily = v),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.t('عند انتهاء الحصة', 'When quota ends'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<QuotaAction>(
                    segments: [
                      ButtonSegment(
                        value: QuotaAction.notify,
                        label: Text(s.t('تنبيه', 'Notify')),
                      ),
                      ButtonSegment(
                        value: QuotaAction.throttle,
                        label: Text(s.t('إبطاء', 'Slow')),
                      ),
                      ButtonSegment(
                        value: QuotaAction.block,
                        label: Text(s.t('فصل', 'Block')),
                      ),
                    ],
                    selected: {_action},
                    onSelectionChanged: (v) =>
                        setState(() => _action = v.first),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.t('إيقاف الإنترنت مؤقتاً', 'Pause internet')),
                    value: _paused,
                    onChanged: (v) => setState(() => _paused = v),
                  ),
                  Text(
                    s.t(
                      'تنفيذ الفصل/الإبطاء بدقة يحتاج OpenWrt أو MikroTik أو جهاز وسيط؛ على راوترات الشركات العادية قد لا يتنفذ تلقائياً.',
                      'Exact block/slow enforcement needs OpenWrt, MikroTik, or an intermediary; standard ISP routers may not enforce it automatically.',
                    ),
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        c.updateMemberQuota(
                          id: m.id,
                          monthlyGB: _monthly,
                          dailyGB: _daily,
                          action: _action,
                          paused: _paused,
                        );
                        Navigator.pop(context);
                      },
                      child: Text(s.t('حفظ التحكم', 'Save control')),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.t('أجهزة العضو', 'Member devices'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (devices.isEmpty)
            Text(s.t('لا توجد أجهزة مرتبطة بعد.', 'No devices assigned yet.')),
          for (final d in devices)
            Card(
              child: ListTile(
                leading: const Icon(Icons.devices_rounded),
                title: Text(d.name),
                subtitle: Text('${d.ip} • ${d.mac}'),
                trailing: Text('${d.usedGB.toStringAsFixed(1)} GB'),
              ),
            ),
        ],
      ),
    );
  }
}
