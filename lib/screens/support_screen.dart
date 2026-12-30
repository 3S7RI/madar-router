import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../state/madar_controller.dart';
import '../widgets/glass.dart';

/// Where someone who likes the app can support it. The destination is not
/// decided yet, so the screen says that plainly instead of sending money
/// anywhere or showing an address that is not his.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key, required this.controller});

  final MadarController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final s = S(c.language);
    final style = c.style;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(s.t('ادعم المطور', 'Support the developer')),
        backgroundColor: Colors.transparent,
      ),
      body: GlassGround(
        style: style,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Glass(
              style: style,
              radius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.favorite_rounded, color: style.accent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        s.t('مدار مجاني', 'Madar is free'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: style.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.t(
                      'لو التطبيق عجبك ووفّر عليك وقت، تقدر تدعم تطويره. الدعم بيروح لتطوير مدار نفسه: إصلاحات، ودعم راوترات أكتر، وتحديثات.',
                      'If the app helped you, you can support its development. Support goes into Madar itself: fixes, more routers, and updates.',
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.55,
                      color: style.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Glass(
              style: style,
              radius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.t('وسيلة الدعم', 'How to send it'),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: style.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.t(
                      'لسه بتتحدد. أول ما تختار الوسيلة، هتلاقيها هنا في الشاشة دي، ومش هتلاقي أي رقم أو حساب تاني في التطبيق.',
                      'Still being decided. As soon as the method is chosen it appears here, and there is no other number or account anywhere in the app.',
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: style.muted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: style.accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: null,
                    child: Text(
                      s.t('الدعم هيتفتح قريب', 'Support opens soon'),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
