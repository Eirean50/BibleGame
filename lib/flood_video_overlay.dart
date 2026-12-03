import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart' show Vector2;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';
import 'package:video_player/video_player.dart';

import 'genesis_music.dart';
import 'story_dialogue_panel.dart';
import 'sword_sound.dart';
import 'ui_click_sound.dart';

const floodScript = [
  'I am going to bring floodwaters on the earth to destroy all life under the heavens, every creature that has the breath of life in it. Everything on earth will perish.',
  'But I will establish my covenant with you, and you will enter the ark—you and your sons and your wife and your sons’ wives with you.',
];

/// An uninterrupted movie: dialogue advances on its own, never on a tap.
class FloodVideoOverlay extends StatefulWidget {
  const FloodVideoOverlay({
    super.key,
    this.music,
    this.playbackRequested,
    this.onFinished,
  });
  final SwordSound? music;
  final ValueListenable<bool>? playbackRequested;
  final VoidCallback? onFinished;
  static const asset = 'assets/images/Flood.mp4';
  static const characterSeconds = .045;
  static const entryFadeDuration = 2.5;
  static const dialogueStart = entryFadeDuration;
  static double get covenantStart =>
      dialogueStart + floodScript.first.length * characterSeconds + 4;

  @override
  State<FloodVideoOverlay> createState() => _FloodVideoOverlayState();
}

class _FloodVideoOverlayState extends State<FloodVideoOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  VideoPlayerController? _controller;
  late final SwordSound _music =
      widget.music ??
      SwordSound(
        asset: GenesisMusic.serpentAsset,
        volume: .14,
        loop: true,
        mixWithOthers: true,
      );
  late final Ticker _ticker;
  Duration? _lastTick;
  double _elapsed = 0;
  bool _ready = false;
  bool _paused = false;
  bool _failed = false;
  bool _musicPlaying = false;
  bool _started = false;
  bool _finished = false;
  double _exitElapsed = 0;
  double get _exitOpacity {
    final t = ((_exitElapsed - 3) / 1.5).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  bool get _requested => widget.playbackRequested?.value ?? true;
  double _entryGain(double time) {
    final t = (time / FloodVideoOverlay.entryFadeDuration).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.playbackRequested?.addListener(_playWhenRequested);
    _ticker = createTicker(_tick)..start();
    unawaited(_load());
  }

  Future<void> _load() async {
    final previous = _controller;
    previous?.removeListener(_videoChanged);
    final controller = VideoPlayerController.asset(
      FloodVideoOverlay.asset,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = controller;
    controller.addListener(_videoChanged);
    setState(() {
      _failed = false;
      _ready = false;
      _elapsed = 0;
      _started = false;
      _finished = false;
      _exitElapsed = 0;
    });
    if (previous != null) unawaited(previous.dispose());
    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
      if (!mounted || controller != _controller || _failed) return;
      await controller.setVolume(0);
      await controller.setLooping(false);
      if (!mounted || controller != _controller || _failed) return;
      setState(() => _ready = true);
      _playWhenRequested();
    } catch (error) {
      if (mounted && controller == _controller) _fail(error);
    }
  }

  void _playWhenRequested() {
    if (!mounted || !_requested) return;
    setState(() {});
    if (!_ready || _paused || _failed || _started) return;
    _started = true;
    unawaited(_resume());
  }

  void _videoChanged() {
    if (!mounted || _failed) return;
    if (_controller!.value.hasError) _fail(_controller!.value.errorDescription);
  }

  void _fail(Object? error) {
    if (_failed) return;
    debugPrint('Flood video could not play: $error');
    setState(() => _failed = true);
    _stopMusic();
    unawaited(_controller!.pause());
  }

  void _stopMusic() {
    if (!_musicPlaying) return;
    _musicPlaying = false;
    unawaited(_music.stop());
  }

  void _tick(Duration time) {
    final dt = _lastTick == null
        ? 0.0
        : (time - _lastTick!).inMicroseconds / 1e6;
    _lastTick = time;
    if (!_requested || !_ready || _failed || _paused || _finished) return;
    final video = _controller!.value;
    // Do not consume narration while loading, buffering, or backgrounded.
    if (video.isBuffering || (!video.isPlaying && !video.isCompleted)) {
      _stopMusic();
      return;
    }
    if (!_musicPlaying) {
      _musicPlaying = true;
      unawaited(_music.setGain(_entryGain(_elapsed)));
      unawaited(_music.play());
    }
    if (_elapsed < FloodVideoOverlay.entryFadeDuration) {
      final gain = _entryGain(_elapsed + dt);
      unawaited(_music.setGain(gain));
      unawaited(_controller!.setVolume(gain));
    }
    final end =
        FloodVideoOverlay.covenantStart +
        floodScript.last.length * FloodVideoOverlay.characterSeconds;
    final alreadyRead = _elapsed >= end;
    if (_elapsed < end) setState(() => _elapsed = math.min(end, _elapsed + dt));
    if (widget.onFinished != null && video.isCompleted && alreadyRead) {
      setState(() => _exitElapsed += dt);
      unawaited(_music.setGain(1 - _exitOpacity));
      if (_exitElapsed >= 4.5) {
        _finished = true;
        _stopMusic();
        unawaited(_controller!.pause());
        widget.onFinished!();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
    _lastTick = null;
    if (_paused) {
      unawaited(_controller?.pause());
      _stopMusic();
    } else if (_requested &&
        _ready &&
        !_failed &&
        !_controller!.value.isCompleted) {
      _started = true;
      unawaited(_resume());
    }
  }

  Future<void> _resume() async {
    try {
      await _controller?.play();
    } catch (error) {
      if (mounted) _fail(error);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.playbackRequested?.removeListener(_playWhenRequested);
    _ticker.dispose();
    _controller?.removeListener(_videoChanged);
    unawaited(_controller?.dispose());
    unawaited(_music.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !_requested
      ? const SizedBox.shrink()
      : ColoredBox(
          color: Colors.black,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;
              final panelWidth = math.min(width - 24, 1160.0);
              final panelHeight = math.min(
                height - 24,
                width < 500
                    ? (height * .44).clamp(180.0, 280.0)
                    : (height * .28).clamp(144.0, 220.0),
              );
              final padding = width < 500 ? 20.0 : 26.0;
              final lineIndex = _elapsed >= FloodVideoOverlay.covenantStart
                  ? 1
                  : 0;
              final line = floodScript[lineIndex];
              final start = lineIndex == 0
                  ? FloodVideoOverlay.dialogueStart
                  : FloodVideoOverlay.covenantStart;
              final count =
                  ((_elapsed - start) / FloodVideoOverlay.characterSeconds +
                          1e-8)
                      .floor()
                      .clamp(0, line.length);
              var fontSize = width < 700
                  ? 20.0
                  : width < 1400
                  ? 24.0
                  : 28.0;
              TextStyle style() => TextStyle(
                fontFamily: 'PixelifySans',
                fontSize: fontSize,
                height: 1.12,
                color: const Color(0xFF302015),
              );
              final scaler = MediaQuery.textScalerOf(context);
              // Measure the full line, so the font and box stay still as letters appear.
              final painter = TextPainter(
                textDirection: TextDirection.ltr,
                textScaler: scaler,
              );
              do {
                painter.text = TextSpan(text: line, style: style());
                painter.layout(maxWidth: panelWidth - padding * 2);
                if (painter.height <= panelHeight - 64 || fontSize <= 8) break;
                fontSize -= 1;
              } while (true);
              painter.dispose();
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (_ready)
                    Opacity(
                      opacity: _entryGain(_elapsed),
                      child: ClipRect(
                        child: SizedBox.expand(
                          child: FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: _controller!.value.size.width,
                              height: _controller!.value.size.height,
                              child: VideoPlayer(_controller!),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (!_ready && !_failed)
                    const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFF4CB80),
                      ),
                    ),
                  if (_ready &&
                      !_failed &&
                      _elapsed >= FloodVideoOverlay.dialogueStart)
                    Positioned(
                      left: (width - panelWidth) / 2,
                      bottom: 12,
                      width: panelWidth,
                      height: panelHeight,
                      child: CustomPaint(
                        key: const ValueKey('flood-dialogue-panel'),
                        painter: _DialoguePainter(),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            padding,
                            12,
                            padding,
                            20,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'GENESIS / THE FLOOD',
                                maxLines: 1,
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  fontFamily: 'PixelifySans',
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF6B4025),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                line.substring(0, count),
                                key: const ValueKey('flood-dialogue'),
                                style: style(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_exitOpacity > 0)
                    IgnorePointer(
                      child: ColoredBox(
                        color: Color.fromRGBO(0, 0, 0, _exitOpacity),
                      ),
                    ),
                  if (_failed)
                    Center(
                      child: Container(
                        color: const Color(0xDD101426),
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Hindi ma-play ang video.',
                              style: TextStyle(color: Color(0xFFFFE9BC)),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: UiClickSound.wrap(_load),
                              child: const Text('Subukang muli'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
}

class _DialoguePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) =>
      (StoryDialoguePanel()..size = Vector2(size.width, size.height)).render(
        canvas,
      );
  @override
  bool shouldRepaint(_DialoguePainter oldDelegate) => false;
}
