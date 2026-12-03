import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart' show Vector2;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:video_player/video_player.dart';

import 'story_dialogue_panel.dart';
import 'ui_click_sound.dart';

class ScriptureVideoLine {
  const ScriptureVideoLine(this.text, this.reference);
  final String text, reference;
}

/// Full-screen scripture movie with stable dialogue geometry and owned audio.
class ScriptureVideoOverlay extends StatefulWidget {
  const ScriptureVideoOverlay({
    super.key,
    required this.asset,
    required this.lines,
    required this.title,
    required this.id,
    this.loop = false,
    this.interactive = false,
    this.onFinished,
    this.animatedImage = false,
    this.finishOnLastLine = false,
    this.endHold = 2,
  });
  final String asset, title, id;
  final List<ScriptureVideoLine> lines;
  final bool loop, interactive;
  final bool animatedImage, finishOnLastLine;
  final double endHold;
  final VoidCallback? onFinished;
  @override
  State<ScriptureVideoOverlay> createState() => _ScriptureVideoOverlayState();
}

class _ScriptureVideoOverlayState extends State<ScriptureVideoOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  VideoPlayerController? _controller;
  late final Ticker _ticker;
  Duration? _lastTick;
  double _elapsed = 0;
  double _lineElapsed = 0, _exitElapsed = 0;
  int _lineIndex = 0;
  bool _finished = false;
  bool _exiting = false;
  ScriptureVideoLine get _line => widget.lines.isEmpty
      ? const ScriptureVideoLine('', '')
      : widget.lines[_lineIndex];
  double get _exitOpacity =>
      ((_exitElapsed - widget.endHold) / 1).clamp(0.0, 1.0);
  bool _ready = false, _failed = false, _paused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _paused =
        WidgetsBinding.instance.lifecycleState != null &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
    _ticker = createTicker(_tick)..start();
    if (widget.animatedImage) {
      _ready = true;
    } else {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final previous = _controller;
    previous?.removeListener(_videoChanged);
    final controller = VideoPlayerController.asset(widget.asset);
    _controller = controller;
    controller.addListener(_videoChanged);
    setState(() {
      _ready = false;
      _failed = false;
      _elapsed = 0;
      _exitElapsed = 0;
      _finished = false;
      // Retry the current passage; don't send a reader back to verse one.
      _lastTick = null;
    });
    if (previous != null) unawaited(previous.dispose());
    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
      if (!mounted || controller != _controller || _failed) return;
      await controller.setLooping(widget.loop);
      await controller.setVolume(1);
      if (!mounted || controller != _controller || _failed) return;
      setState(() => _ready = true);
      if (!_paused) await _play();
    } catch (_) {
      if (mounted && controller == _controller) _fail();
    }
  }

  void _videoChanged() {
    if (mounted && !_failed && _controller!.value.hasError) _fail();
  }

  void _fail() {
    setState(() => _failed = true);
    unawaited(_controller?.pause());
  }

  Future<void> _play() async {
    try {
      await _controller?.play();
    } catch (_) {
      if (mounted) _fail();
    }
  }

  void _tick(Duration time) {
    final dt = _lastTick == null
        ? 0.0
        : (time - _lastTick!).inMicroseconds / 1e6;
    _lastTick = time;
    if (!_ready || _failed || _paused || _finished) return;
    final video = _controller?.value;
    if (video != null &&
        (video.isBuffering || (!video.isPlaying && !video.isCompleted))) {
      return;
    }
    final end = _line.text.length * .035;
    final alreadyRead = _lineElapsed >= end;
    final entryBefore = _elapsed;
    if (_elapsed < 1 || _lineElapsed < end) {
      setState(() {
        _elapsed = math.min(1, _elapsed + dt);
        _lineElapsed = math.min(
          end,
          _lineElapsed + math.max(0, dt - math.max(0, 1 - entryBefore)),
        );
      });
    }
    if ((!widget.loop || _exiting) &&
        widget.onFinished != null &&
        (video?.isCompleted == true || _exiting) &&
        alreadyRead) {
      setState(() => _exitElapsed += dt);
      unawaited(_controller?.setVolume(1 - _exitOpacity));
      if (_exitElapsed >= widget.endHold + 1) {
        _finished = true;
        unawaited(_controller?.pause());
        widget.onFinished!();
      }
    }
  }

  void _advance() {
    if (!widget.interactive ||
        !_ready ||
        _failed ||
        _paused ||
        _exiting ||
        _elapsed < 1) {
      return;
    }
    final end = _line.text.length * .035;
    if (_lineElapsed < end) {
      setState(() => _lineElapsed = end);
    } else if (_lineIndex < widget.lines.length - 1) {
      UiClickSound.play();
      setState(() {
        _lineIndex++;
        _lineElapsed = 0;
      });
    } else if (widget.finishOnLastLine) {
      setState(() => _exiting = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
    _lastTick = null;
    if (_paused) {
      unawaited(_controller?.pause());
    } else if (_ready &&
        !_failed &&
        _controller != null &&
        !_controller!.value.isCompleted) {
      unawaited(_play());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _controller?.removeListener(_videoChanged);
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: widget.interactive,
    onKeyEvent: (_, event) {
      if (widget.interactive &&
          event is KeyDownEvent &&
          [
            LogicalKeyboardKey.enter,
            LogicalKeyboardKey.space,
            LogicalKeyboardKey.arrowRight,
          ].contains(event.logicalKey)) {
        _advance();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.interactive ? _advance : null,
      child: ColoredBox(
        color: Colors.black,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final width = math.min(1160.0, bounds.maxWidth - 24);
            final height = math.min(
              bounds.maxHeight - 24,
              bounds.maxWidth < 500
                  ? 220.0
                  : (bounds.maxHeight * .28).clamp(144.0, 220.0),
            );
            var font = bounds.maxWidth < 700 ? 20.0 : 26.0;
            TextStyle style() => TextStyle(
              fontFamily: 'PixelifySans',
              fontSize: font,
              height: 1.12,
              color: const Color(0xFF302015),
            );
            final measure = TextPainter(
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context),
            );
            do {
              measure.text = TextSpan(text: _line.text, style: style());
              measure.layout(maxWidth: math.max(1, width - 44));
              if (measure.height <= height - 70 || font <= 8) break;
              font--;
            } while (true);
            measure.dispose();
            final count = (_lineElapsed / .035 + 1e-8).floor().clamp(
              0,
              _line.text.length,
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                if (_ready)
                  Opacity(
                    opacity: Curves.easeInOut.transform(
                      (_elapsed / 1.0).clamp(0.0, 1.0),
                    ),
                    child: widget.animatedImage
                        ? Image.asset(
                            widget.asset,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          )
                        : ClipRect(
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
                    child: CircularProgressIndicator(color: Color(0xFFF4CB80)),
                  ),
                if (_ready &&
                    !_failed &&
                    _elapsed >= 1 &&
                    widget.lines.isNotEmpty)
                  Positioned(
                    left: (bounds.maxWidth - width) / 2,
                    bottom: 12,
                    width: width,
                    height: height,
                    child: CustomPaint(
                      key: ValueKey('${widget.id}-dialogue-panel'),
                      painter: _ScripturePanelPainter(),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 15, 22, 15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                fontFamily: 'PixelifySans',
                                fontSize: 12,
                                color: Color(0xFF6B4025),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Text(
                                _line.text.substring(0, count),
                                key: ValueKey('${widget.id}-dialogue'),
                                style: style(),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _line.reference,
                                    textScaler: TextScaler.noScaling,
                                    style: TextStyle(
                                      fontFamily: 'PixelifySans',
                                      fontSize: 13,
                                      color: Color(0xFF6B4025),
                                    ),
                                  ),
                                ),
                                if (widget.interactive &&
                                    (_lineIndex < widget.lines.length - 1 ||
                                        widget.finishOnLastLine))
                                  Flexible(
                                    child: Text(
                                      kIsWeb
                                          ? 'Click to continue'
                                          : 'Tap to continue',
                                      textScaler: TextScaler.noScaling,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'PixelifySans',
                                        fontSize: 11,
                                        color: Color(0xFF6B4025),
                                      ),
                                    ),
                                  ),
                              ],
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
                    child: FilledButton.icon(
                      key: ValueKey('${widget.id}-retry'),
                      onPressed: UiClickSound.wrap(_load),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play scene'),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _ScripturePanelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) =>
      (StoryDialoguePanel()..size = Vector2(size.width, size.height)).render(
        canvas,
      );
  @override
  bool shouldRepaint(_ScripturePanelPainter oldDelegate) => false;
}
