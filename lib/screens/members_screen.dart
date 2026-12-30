import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';
import '../state/madar_controller.dart';
import '../core/app_strings.dart';
import '../theme/madar_theme.dart';
import 'member_control_screen.dart';

class MembersScreen extends StatelessWidget {
  const MembersScreen({super.key, required this.controller});

  final MadarController controller;

  String _actionLabel(QuotaAction a) => switch (a) {
    QuotaAction.notify => 'تنبيه فقط',
    QuotaAction.throttle => 'إبطاء السرعة',
    QuotaAction.block => 'فصل تلقائي',
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final allocated = controller.totalAllocatedGB;
    final overAllocated = allocated > controller.planGB;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S(controller.language).quotaDistribution,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'الموزع: ${allocated.toStringAsFixed(0)} GB من ${controller.planGB.toStringAsFixed(0)} GB'
                        '${overAllocated ? ' • تجاوزت الباقة!' : ' • متاح ${(controller.planGB - allocated).toStringAsFixed(0)} GB'}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: overAllocated
                              ? MadarColors.warning
                              : scheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openMemberSheet(context),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: Text(S(controller.language).addMember),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final m in controller.members) ...[
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                controller.palette.cardRadius,
              ),
              side: BorderSide(
                color: m.paused
                    ? MadarColors.error.withValues(alpha: 0.6)
                    : scheme.outline,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(
                controller.palette.cardRadius,
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MemberControlScreen(
                    controller: controller,
                    memberId: m.id,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: Color(m.colorValue),
                          child: Text(
                            m.name.isEmpty ? '?' : m.name.substring(0, 1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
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
                                      m.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (m.paused) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: MadarColors.error.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'موقوف',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: MadarColors.error,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                '${m.role} • ${controller.deviceCountForMember(m.id)} أجهزة',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: scheme.onSurface.withValues(
                                        alpha: 0.65,
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: m.paused ? 'استئناف' : 'إيقاف مؤقت',
                          onPressed: () {
                            controller.toggleMemberPaused(m.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  m.paused
                                      ? 'تم إيقاف الإنترنت عن ${m.name}'
                                      : 'تم تشغيل الإنترنت لـ ${m.name}',
                                ),
                              ),
                            );
                          },
                          icon: Icon(
                            m.paused
                                ? Icons.play_circle_outline_rounded
                                : Icons.pause_circle_outline_rounded,
                            color: m.paused
                                ? MadarColors.success
                                : MadarColors.warning,
                          ),
                        ),
                        IconButton(
                          tooltip: 'تعديل',
                          onPressed: () =>
                              _openMemberSheet(context, existing: m),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'المستهلك: ${m.usedGB.toStringAsFixed(1)} GB',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'متبقي ${m.remainingGB.toStringAsFixed(1)} من ${m.monthlyGB.toStringAsFixed(0)} GB (${m.percent.round()}%)',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: scheme.onSurface.withValues(alpha: 0.65),
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (m.percent / 100).clamp(0, 1),
                        minHeight: 9,
                        backgroundColor: scheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          m.paused
                              ? Colors.grey
                              : m.percent >= 100
                              ? MadarColors.error
                              : m.percent >= 80
                              ? MadarColors.warning
                              : Color(m.colorValue),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _MetaChip(label: 'يومي: ${m.dailyGB} GB'),
                        const SizedBox(width: 8),
                        _MetaChip(label: _actionLabel(m.action)),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            final note = controller.addUsageToMember(m.id, 2.5);
                            if (note.isNotEmpty) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(note)));
                            }
                          },
                          child: const Text('+2.5 GB تجربة'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  void _openMemberSheet(BuildContext context, {MemberProfile? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final roleCtrl = TextEditingController(
      text: existing?.role ?? 'عضو بالمنزل',
    );
    final monthlyCtrl = TextEditingController(
      text: (existing?.monthlyGB ?? 30).toStringAsFixed(0),
    );
    final dailyCtrl = TextEditingController(
      text: (existing?.dailyGB ?? 1.5).toStringAsFixed(1),
    );
    var action = existing?.action ?? QuotaAction.notify;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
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
                  existing == null
                      ? 'إضافة عضو جديد'
                      : 'تعديل حصة ${existing.name}',
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم العضو'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roleCtrl,
                  decoration: const InputDecoration(labelText: 'الصفة'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: monthlyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'الحصة الشهرية (GB)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: dailyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'الحد اليومي (GB)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<QuotaAction>(
                  initialValue: action,
                  decoration: const InputDecoration(
                    labelText: 'عند انتهاء الحصة',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: QuotaAction.notify,
                      child: Text('إرسال تنبيه فقط'),
                    ),
                    DropdownMenuItem(
                      value: QuotaAction.throttle,
                      child: Text('إبطاء السرعة إلى 2 Mbps'),
                    ),
                    DropdownMenuItem(
                      value: QuotaAction.block,
                      child: Text('فصل الإنترنت تلقائياً'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => action = v);
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (existing != null)
                      TextButton(
                        onPressed: () {
                          controller.deleteMember(existing.id);
                          Navigator.pop(ctx);
                        },
                        child: const Text(
                          'حذف',
                          style: TextStyle(color: MadarColors.error),
                        ),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('إلغاء'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        controller.upsertMember(
                          id: existing?.id,
                          name: name,
                          role: roleCtrl.text.trim().isEmpty
                              ? 'عضو'
                              : roleCtrl.text.trim(),
                          monthlyGB: (double.tryParse(monthlyCtrl.text) ?? 30)
                              .clamp(1, 1000),
                          dailyGB: (double.tryParse(dailyCtrl.text) ?? 1.5)
                              .clamp(0.5, 100),
                          action: action,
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

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }
}
