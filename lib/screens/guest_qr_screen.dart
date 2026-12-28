import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_strings.dart';
import '../core/qr_crypto.dart';
import '../state/madar_controller.dart';

/// Encrypted QR sharing + temporary guest QR with expiry countdown.
class GuestQrScreen extends StatefulWidget {
  const GuestQrScreen({super.key, required this.controller});
  final MadarController controller;
  @override
  State<GuestQrScreen> createState() => _GuestQrScreenState();
}

class _GuestQrScreenState extends State<GuestQrScreen> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      widget.controller.expireGuestIfNeeded();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _remaining(S s) {
    final exp = widget.controller.guestExpiresAt;
    if (exp == null) return '';
    final d = exp.difference(DateTime.now());
    if (d.isNegative) return s.t('منتهي', 'Expired');
    final h = d.inHours, m = d.inMinutes % 60, sec = d.inSeconds % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = S(c.language);
    final mainQr = MadarQrCrypto.encode(
      ssid: c.wifi.ssid24,
      password: c.wifi.pass24,
    );
    final guestQr = c.guestExpiresAt == null
        ? null
        : MadarQrCrypto.encode(
            ssid: c.wifi.guestSsid,
            password: c.guestTempPassword,
            expiresAt: c.guestExpiresAt,
            guest: true,
          );
    final supportsGuest = c.currentDriverMeta.capabilities.guestWifi;
    return Scaffold(
      appBar: AppBar(title: Text(s.guestQr)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    s.encryptedQr,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.t(
                      'كاميرا عادية هتشوف نص مشفر بس، الباسورد مش بيظهر.',
                      'A normal camera sees only encrypted text; the password never shows.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(c.palette.cardRadius),
                    ),
                    child: QrImageView(data: mainQr, size: 190),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    c.wifi.ssid24,
                    style: const TextStyle(fontWeight: FontWeight.w700),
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.t('وصول ضيف مؤقت', 'Temporary guest access'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (label, dur) in [
                        ('30m', const Duration(minutes: 30)),
                        ('1h', const Duration(hours: 1)),
                        ('3h', const Duration(hours: 3)),
                        ('24h', const Duration(hours: 24)),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: false,
                          onSelected: (_) =>
                              setState(() => c.createTemporaryGuest(dur)),
                        ),
                    ],
                  ),
                  if (guestQr != null) ...[
                    const SizedBox(height: 14),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                            c.palette.cardRadius,
                          ),
                        ),
                        child: QrImageView(data: guestQr, size: 190),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      c.guestExpired
                          ? s.t(
                              'انتهت المدة — الوصول مقفول في التطبيق',
                              'Expired — access closed in app',
                            )
                          : '${s.t('الوقت المتبقي', 'Time left')}: ${_remaining(s)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      supportsGuest
                          ? s.t(
                              'عند الانتهاء هيتقفل واي فاي الضيوف.',
                              'Guest Wi-Fi closes at expiry.',
                            )
                          : s.t(
                              'راوترك مش بيدعم قفل الضيوف تلقائياً من التطبيق: عند الانتهاء غيّر باسورد الضيوف من صفحة الراوتر.',
                              'Your router does not support automatic guest cutoff from the app: change the guest password on the router at expiry.',
                            ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
