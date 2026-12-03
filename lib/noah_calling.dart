import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/sprite.dart';
import 'package:flutter/painting.dart';

import 'dialogue_safe_area.dart';
import 'flying_bird.dart';
import 'keyed_art.dart';
import 'narrated_scene.dart';
import 'sword_sound.dart';
import 'noah_music.dart';

const noahCallingVerse =
    'And God said to Noah, "I have determined to make an end of all flesh, for the earth is filled with violence because of them; now I am going to destroy them along with the earth.';

class NoahCalling extends NarratedScene {
  NoahCalling({
    SwordSound? choir,
    NoahMusic? music,
    this.onContinue,
    this.onPrepareNext,
  }) : music = music ?? NoahMusic(sound: choir),
       _ownsMusic = music == null,
       super(
         script: const [noahCallingVerse],
         onFinished: onContinue ?? () {},
         heading: 'GENESIS / GOD SPEAKS TO NOAH',
         endHint: 'TAP TO CONTINUE >',
       );

  static const choirAsset = NoahMusic.asset;
  final NoahMusic music;
  final bool _ownsMusic;
  final VoidCallback? onContinue;
  final VoidCallback? onPrepareNext;
  static const departureDuration = 2.5;
  bool _departing = false, _departed = false;
  double _departureTime = 0;
  double get departureOpacity {
    final t = (_departureTime / departureDuration).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  bool get canAdvance => !_departing;

  @override
  void finishCutscene() {
    if (onContinue == null || isTyping || !isNarrationVisible || _departing) {
      return;
    }
    _departing = true;
    onPrepareNext?.call();
  }

  bool _audioPaused = false;
  bool _audioDisposed = false;

  @override
  void onMount() {
    super.onMount();
    _playChoirIfReady();
  }

  @override
  void updateTree(double dt) {
    super.updateTree(dt);
    _playChoirIfReady();
    if (_departing && !_departed && !_audioPaused && !_audioDisposed) {
      _departureTime += math.max(0, dt);
      music.setGain(1 - departureOpacity);
      if (_departureTime >= departureDuration) {
        _departed = true;
        onContinue?.call();
      }
    }
  }

  void _playChoirIfReady() {
    if (!_audioPaused && !_audioDisposed && !_departed) {
      music.start();
    }
  }

  void pauseAudio() {
    if (_audioDisposed || _audioPaused) return;
    _audioPaused = true;
    music.pause();
  }

  void resumeAudio() {
    if (_audioDisposed) return;
    _audioPaused = false;
    music.resume();
    _playChoirIfReady();
  }

  void disposeScene() {
    if (!_audioDisposed) {
      _audioDisposed = true;
      if (_ownsMusic) music.dispose();
    }
    backdrop.disposeArt();
  }

  @override
  void onRemove() {
    disposeScene();
    super.onRemove();
  }

  @override
  final NoahCallingBackdrop backdrop = NoahCallingBackdrop();
  @override
  bool get isNarrationVisible =>
      backdrop.elapsed >= NoahCallingBackdrop.verseStart;
  @override
  bool get canFinish => onContinue != null;
  @override
  String get waitingHint => 'GENESIS 6:13';

  @override
  void renderTree(Canvas canvas) {
    super.renderTree(canvas);
    if (departureOpacity > 0) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(0, 0, 0, departureOpacity),
      );
    }
    if (backdrop.elapsed < NoahCallingBackdrop.fadeDuration) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()
          ..color = Color.fromRGBO(
            0,
            0,
            0,
            1 - backdrop.elapsed / NoahCallingBackdrop.fadeDuration,
          ),
      );
    }
  }
}

class NoahCallingBackdrop extends PositionComponent with DialogueSafeArea {
  static const fadeDuration = 2.5;
  static const lookStart = 3.0;
  static const lookDuration = 4.5;
  static const verseStart = lookStart + lookDuration;
  double elapsed = 0;
  Sprite? _house;
  Sprite? _noahSheet;
  Sprite? _birdSheet;
  final _poses = <Sprite>[];
  SpriteAnimationTicker? _dove;
  bool _disposed = false;
  int get poseIndex =>
      (((elapsed - lookStart) / lookDuration).clamp(0.0, 1.0) * 5).floor();
  double get lightStrength => ((elapsed - 2.5) / 3).clamp(0.0, 1.0);
  Offset get noahFeet => Offset(size.x * .48, actionHeight * .90);

  @override
  Future<void> onLoad() async {
    _house = await loadKeyedArt('noahhouse.png');
    _noahSheet = await loadKeyedArt('noahkneel-clean.png');
    final image = _noahSheet!.image;
    // Equal crops around aligned staff/knee anchors, with the final pose held.
    for (final y in [24.0, 536.0]) {
      for (final x in [70.0, 550.0, 1054.0]) {
        _poses.add(
          Sprite(image, srcPosition: Vector2(x, y), srcSize: Vector2(350, 450)),
        );
      }
    }
    _birdSheet = await loadKeyedArt('Bird.png');
    _dove = birdWingAnimation(_birdSheet!.image).createTicker();
  }

  @override
  void update(double dt) {
    final step = math.max(0.0, dt);
    elapsed += step;
    _dove?.update(step);
  }

  @override
  void render(Canvas canvas) {
    if (_house == null || _poses.isEmpty || _disposed) return;
    final viewport = Offset.zero & size.toSize();
    // Keep the yard above the dialogue and extend its grass into the foreground.
    // Do not stretch the source artwork's exposed soil border across the screen.
    final grass = Rect.fromLTWH(
      _house!.image.width * .37,
      _house!.image.height * .87,
      _house!.image.width * .38,
      _house!.image.height * .055,
    );
    final foreground = Rect.fromLTRB(0, actionHeight, size.x, size.y);
    final grassFit = applyBoxFit(BoxFit.cover, grass.size, foreground.size);
    canvas.drawImageRect(
      _house!.image,
      Alignment.center.inscribe(grassFit.source, grass),
      foreground,
      Paint()..filterQuality = FilterQuality.none,
    );
    canvas.save();
    canvas.scale(1, actionHeight / size.y);
    {
      final scenery = Rect.fromLTWH(
        0,
        0,
        _house!.src.width,
        _house!.src.height * .915,
      );
      final fit = applyBoxFit(BoxFit.cover, scenery.size, size.toSize());
      canvas.drawImageRect(
        _house!.image,
        const Alignment(-.4, 0).inscribe(fit.source, scenery),
        viewport,
        Paint()..filterQuality = FilterQuality.none,
      );
    }
    canvas.restore();
    // Dim the surroundings just enough to make the heavenly light readable.
    canvas.drawRect(
      viewport,
      Paint()..color = Color.fromRGBO(9, 18, 31, .27 * lightStrength),
    );
    final feet = noahFeet;
    final height = math.min(actionHeight * .43, size.x * .38);
    final beamTop = Offset(feet.dx + size.x * .14, -30);
    final beamWidth = math.max(height * .66, size.x * .08);
    final shimmer = lightStrength * (.86 + .14 * math.sin(elapsed * 1.6));
    for (var ray = 0; ray < 3; ray++) {
      final spread = beamWidth * (1 + ray * .32);
      final cone = Path()
        ..moveTo(beamTop.dx - 12, beamTop.dy)
        ..lineTo(beamTop.dx + 12, beamTop.dy)
        ..lineTo(feet.dx + spread, feet.dy)
        ..quadraticBezierTo(feet.dx, feet.dy + 25, feet.dx - spread, feet.dy)
        ..close();
      canvas.drawPath(
        cone,
        Paint()
          ..shader = ui.Gradient.linear(beamTop, feet, [
            Color.fromRGBO(255, 251, 215, .16 * shimmer),
            Color.fromRGBO(255, 238, 171, .10 * shimmer),
          ]),
      );
    }
    final halo = Rect.fromCenter(
      center: feet,
      width: beamWidth * 2.3,
      height: height * .25,
    );
    canvas.drawOval(
      halo,
      Paint()
        ..shader = ui.Gradient.radial(feet, beamWidth * 1.2, [
          Color.fromRGBO(255, 242, 180, .48 * shimmer),
          const Color(0x00FFF2B4),
        ]),
    );
    _renderShimmer(canvas, beamTop, feet, beamWidth, height, shimmer);
    _poses[poseIndex].render(
      canvas,
      position: Vector2(feet.dx, feet.dy),
      size: Vector2(height * 350 / 450, height),
      anchor: Anchor.bottomCenter,
      overridePaint: Paint()..filterQuality = FilterQuality.none,
    );

    // The dove circles nearby with continuous wingbeats, above the dialogue.
    final phase = elapsed * .48;
    final birdWidth = math.min(70.0, size.x * .13);
    final birdCenter = Offset(
      feet.dx + math.cos(phase) * size.x * .17,
      math.max(birdWidth, feet.dy - height * 1.12) + math.sin(phase * 2) * 12,
    );
    final bird = _dove?.getSprite();
    if (bird != null) {
      canvas.save();
      canvas.translate(birdCenter.dx, birdCenter.dy);
      canvas.scale(math.sin(phase) > 0 ? -1 : 1, 1);
      bird.render(
        canvas,
        size: Vector2(birdWidth, birdWidth * .96),
        anchor: Anchor.center,
        overridePaint: Paint()..filterQuality = FilterQuality.none,
      );
      canvas.restore();
    }
  }

  void _renderShimmer(
    Canvas canvas,
    Offset top,
    Offset feet,
    double width,
    double height,
    double strength,
  ) {
    if (strength <= 0) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.x, actionHeight));
    final glowCenter = feet.translate(0, -height * .55);
    canvas.drawCircle(
      glowCenter,
      height * .85,
      Paint()
        ..shader = ui.Gradient.radial(glowCenter, height * .85, [
          Color.fromRGBO(255, 243, 191, .18 * strength),
          const Color(0x00FFF3BF),
        ]),
    );

    // Slowly shifting narrow rays keep the light alive without flashing.
    for (var i = 0; i < 4; i++) {
      final drift = math.sin(elapsed * .4 + i * 1.7) * width * .16;
      final endX = feet.dx + (i - 1.5) * width * .34 + drift;
      final ray = Path()
        ..moveTo(top.dx - 3, top.dy)
        ..lineTo(top.dx + 3, top.dy)
        ..lineTo(endX + width * .08, feet.dy)
        ..lineTo(endX - width * .08, feet.dy)
        ..close();
      canvas.drawPath(
        ray,
        Paint()
          ..shader = ui.Gradient.linear(top, feet, [
            Color.fromRGBO(255, 255, 231, .14 * strength),
            const Color(0x00FFF8D9),
          ]),
      );
    }
    // Fixed seeds make drifting, twinkling motes stable across frames/resizes.
    for (var i = 0; i < 20; i++) {
      final travel = (i * .173 - elapsed * .045) % 1;
      final t = .08 + travel * .87;
      final center = Offset.lerp(top, feet, t)!;
      final side = math.sin(i * 2.399) * width * t * .76;
      final point = center.translate(side + math.sin(elapsed * .6 + i) * 3, 0);
      final twinkle = .5 + .5 * math.sin(elapsed * 2.1 + i * 1.9);
      final alpha = strength * twinkle * twinkle * math.sin(travel * math.pi);
      final radius = (size.x / 700).clamp(.8, 1.4) * (1.5 + i % 3 * .5);
      canvas.drawCircle(
        point,
        radius * 4,
        Paint()
          ..shader = ui.Gradient.radial(point, radius * 4, [
            Color.fromRGBO(255, 236, 155, alpha * .45),
            const Color(0x00FFEC9B),
          ]),
      );
      final star = Path()
        ..moveTo(point.dx, point.dy - radius * 1.8)
        ..lineTo(point.dx + radius * .4, point.dy - radius * .4)
        ..lineTo(point.dx + radius * 1.3, point.dy)
        ..lineTo(point.dx + radius * .4, point.dy + radius * .4)
        ..lineTo(point.dx, point.dy + radius * 1.8)
        ..lineTo(point.dx - radius * .4, point.dy + radius * .4)
        ..lineTo(point.dx - radius * 1.3, point.dy)
        ..lineTo(point.dx - radius * .4, point.dy - radius * .4)
        ..close();
      canvas.drawPath(
        star,
        Paint()..color = Color.fromRGBO(255, 252, 224, alpha * .9),
      );
    }
    canvas.restore();
  }

  void disposeArt() {
    if (_disposed) return;
    _disposed = true;
    _house?.image.dispose();
    _noahSheet?.image.dispose();
    _birdSheet?.image.dispose();
  }

  @override
  void onRemove() {
    disposeArt();
    super.onRemove();
  }
}
