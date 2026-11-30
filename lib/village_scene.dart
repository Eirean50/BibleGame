import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'narrated_scene.dart';
import 'sword_sound.dart';

const villageScript = [
  "[6:11] Now the earth was corrupt in God's sight, and the earth was filled with violence.",
  '[6:12] And God saw that the earth was corrupt; for all flesh had corrupted its ways upon the earth.',
];

class VillageScene extends NarratedScene {
  VillageScene({List<SwordSound>? ambience, this.onReturnToNoah})
    : ambience =
          ambience ??
          [
            for (final entry in audioLayers.entries)
              SwordSound(asset: entry.key, volume: entry.value, loop: true),
          ],
      super(
        script: villageScript,
        onFinished: () {},
        heading: 'GENESIS / A CORRUPT EARTH',
        endHint: 'TAP TO CONTINUE >',
      );

  static const audioLayers = {
    'images/prepared/medieval war Sound Effect.mp3': .40,
    'images/prepared/Burning Fire with sound effects free to use no copyright.mp3':
        .32,
    'images/prepared/Long Scream- Sound Effect.mp3': .22,
    'images/prepared/Angry Man Scream - Sound Effect ProSounds.mp3': .20,
  };
  final List<SwordSound> ambience;
  final VoidCallback? onReturnToNoah;
  static const exitDuration = 3.0;
  double? _exitElapsed;
  bool _exitCompleted = false;
  double get exitOpacity =>
      ((_exitElapsed ?? 0) / exitDuration).clamp(0.0, 1.0);
  double get _audioGain => (_elapsed / 2) * (1 - exitOpacity);
  @override
  final VillageBackdrop backdrop = VillageBackdrop();
  bool _disposed = false;
  bool _playing = false;
  bool _mounted = false;
  double _elapsed = 0;

  @override
  bool get canFinish => onReturnToNoah != null;
  @override
  bool get canAdvance => _exitElapsed == null;
  @override
  String get waitingHint => 'GENESIS 6:11-12';

  @override
  void onMount() {
    super.onMount();
    _mounted = true;
    resumeAudio();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_elapsed < 2 || (_exitElapsed != null && !_exitCompleted)) {
      _elapsed = math.min(2, _elapsed + math.max(0, dt));
      if (_exitElapsed != null) _exitElapsed = _exitElapsed! + math.max(0, dt);
      for (final sound in ambience) {
        unawaited(sound.setGain(_audioGain));
      }
      if (exitOpacity >= 1 && !_exitCompleted) {
        _exitCompleted = true;
        disposeAudio();
        onReturnToNoah?.call();
      }
    }
  }

  @override
  void renderTree(Canvas canvas) {
    super.renderTree(canvas);
    // Fade up from black while the hopeful music fades away.
    if (_elapsed < .8) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(0, 0, 0, 1 - _elapsed / .8),
      );
    }
    if (_exitElapsed != null) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(0, 0, 0, exitOpacity),
      );
    }
  }

  @override
  void finishCutscene() {
    if (!canFinish ||
        !canAdvance ||
        isTyping ||
        textIndex != script.length - 1) {
      return;
    }
    _exitElapsed = 0;
    refreshHint();
  }

  void pauseAudio() {
    if (_disposed || !_playing) return;
    _playing = false;
    for (final sound in ambience) {
      unawaited(sound.stop());
    }
  }

  void resumeAudio() {
    if (_disposed || !_mounted || _playing) return;
    _playing = true;
    for (final sound in ambience) {
      unawaited(sound.setGain(_audioGain));
      unawaited(sound.play());
    }
  }

  void disposeAudio() {
    if (_disposed) return;
    _disposed = true;
    for (final sound in ambience) {
      unawaited(sound.dispose());
    }
  }

  void disposeScene() {
    disposeAudio();
    backdrop.disposeAnimation();
  }

  @override
  void onRemove() {
    disposeScene();
    super.onRemove();
  }
}

/// Decode one GIF frame ahead, retaining only two images instead of the whole
/// animation. Frame durations come from the supplied GIF, including its loop.
class VillageBackdrop extends PositionComponent {
  ui.Codec? _codec;
  ui.FrameInfo? _current;
  ui.FrameInfo? _next;
  bool _decoding = false;
  bool _disposed = false;
  double _frameTime = 0;
  int frameNumber = 0;
  int get frameCount => _codec?.frameCount ?? 0;

  @override
  Future<void> onLoad() async {
    final bytes = await rootBundle.load('assets/images/prepared/Village.gif');
    final codec = await ui.instantiateImageCodec(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      targetWidth: 1280,
      allowUpscaling: false,
    );
    if (_disposed) {
      codec.dispose();
      return;
    }
    _codec = codec;
    await _decodeNext();
    if (_disposed) return;
    _current = _next;
    _next = null;
    await _decodeNext();
  }

  Future<void> _decodeNext() async {
    if (_disposed || _decoding || _codec == null) return;
    _decoding = true;
    try {
      final frame = await _codec!.getNextFrame();
      if (_disposed) {
        frame.image.dispose();
      } else {
        _next = frame;
      }
    } finally {
      _decoding = false;
      if (_disposed) _codec?.dispose();
    }
  }

  @override
  void update(double dt) {
    if (_disposed || _current == null) return;
    _frameTime += math.max(0, dt);
    final duration = math.max(.02, _current!.duration.inMilliseconds / 1000);
    if (_frameTime >= duration && _next != null) {
      _frameTime = 0;
      _current!.image.dispose();
      _current = _next;
      _next = null;
      frameNumber = (frameNumber + 1) % frameCount;
      unawaited(_decodeNext());
    }
  }

  @override
  void render(Canvas canvas) {
    final image = _current?.image;
    if (image == null) return;
    final source = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.cover, source, size.toSize());
    canvas.drawImageRect(
      image,
      Alignment.center.inscribe(fitted.source, Offset.zero & source),
      Offset.zero & size.toSize(),
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  void disposeAnimation() {
    if (_disposed) return;
    _disposed = true;
    _current?.image.dispose();
    _next?.image.dispose();
    if (!_decoding) _codec?.dispose();
  }

  @override
  void onRemove() {
    disposeAnimation();
    super.onRemove();
  }
}
