import 'package:material_ui/material_ui.dart';

import '../services/updater.dart';

/// A strip that appears when a newer build is published.
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key});
  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  bool _show = false;
  double? _progress;
  String? _error;

  @override
  void initState() {
    super.initState();
    Updater.available().then((yes) {
      if (yes && mounted) setState(() => _show = true);
    });
  }

  Future<void> _update() async {
    setState(() {
      _progress = 0;
      _error = null;
    });
    try {
      await Updater.install((p) {
        if (mounted) setState(() => _progress = p);
      });
    } catch (e) {
      _error = '$e'.replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _progress = null);
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final p = _progress;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: ListTile(
        leading: const Icon(Icons.system_update_alt_rounded),
        title: Text(p == null ? 'في تحديث جديد لمدَار' : 'بنحمّل التحديث... ${(p * 100).round()}%'),
        subtitle: p != null
            ? LinearProgressIndicator(value: p == 0 ? null : p)
            : _error == null
                ? null
                : Text(_error!),
        trailing: p == null
            ? FilledButton(onPressed: _update, child: const Text('حدّث'))
            : null,
      ),
    );
  }
}
