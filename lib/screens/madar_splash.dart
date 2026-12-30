// The app's opening: the approved «مدار» intro film (plum-to-teal ground,
// warm glow, the lockup settling in), played from the bundled asset.
//
// The film is the intro; the lockup underneath it is the fallback, drawn from
// the same two bundled fonts, so a device that cannot start the video still
// opens on the brand instead of a black screen.
import 'dart:async';

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../widgets/madar_lockup.dart';

const String kMadarIntroAsset = 'assets/intro/madar_intro.mp4';

class MadarSplash extends StatefulWidget {
  const MadarSplash({super.key, required this.onFinished});
  final VoidCallback onFinished;

  @override
  State<MadarSplash> createState() => _MadarSplashState();
}

class _MadarSplashState extends State<MadarSplash>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _video;
  Timer? _guard;
  bool _finished = false;
  bool _playing = false;

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final controller = VideoPlayerController.asset(kMadarIntroAsset);
    _video = controller;
    // Never hold the app open longer than the film plus a beat.
    _guard = Timer(const Duration(milliseconds: 3400), _finish);
    try {
      await controller.initialize();
      if (!mounted) return;
      await controller.setLooping(false);
      await controller.play();
      controller.addListener(_onTick);
      if (mounted) setState(() => _playing = true);
    } catch (_) {
      // Fall back to the drawn lockup; the guard timer finishes the splash.
      if (mounted) setState(() => _playing = false);
    }
  }

  void _onTick() {
    final v = _video?.value;
    if (v != null && v.isInitialized && v.position >= v.duration) _finish();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _guard?.cancel();
    widget.onFinished();
  }

  @override
  void dispose() {
    _guard?.cancel();
    _video?.removeListener(_onTick);
    _video?.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _video?.value;
    final ready = _playing && v != null && v.isInitialized && v.size.width > 0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF2A0B2F),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // The film's own ground, so there is no flash before it starts.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3A0B3F), Color(0xFF10143A), Color(0xFF06363A)],
                  stops: [0.0, 0.52, 1.0],
                ),
              ),
            ),
            FadeTransition(
              opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
              child: Center(
                child: MadarLockup.dark(
                  width: MediaQuery.sizeOf(context).width * 0.78,
                ),
              ),
            ),
            if (ready)
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: v.size.width,
                    height: v.size.height,
                    child: VideoPlayer(_video!),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
