import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart' hide PointerMoveEvent;
import 'package:flutter/services.dart';

import 'gathering_art.dart';
import 'genesis_music.dart';
import 'keyed_art.dart';
import 'minigame_script.dart';
import 'noah_matching_model.dart';
import 'sword_sound.dart';
import 'ui_click_sound.dart';

/// A second matching game: watch Noah point, then choose one of three cards.
class NoahMatchingGame extends PositionComponent
    with TapCallbacks, KeyboardHandler, HoverCallbacks {
  NoahMatchingGame({
    this.onContinue,
    NoahMatchingModel? model,
    SwordSound? music,
    SwordSound? errorSound,
  }) : model = model ?? NoahMatchingModel(),
       music =
           music ??
           SwordSound(
             asset: GenesisMusic.hopefulAsset,
             volume: .24,
             loop: true,
           ),
       errorSound =
           errorSound ??
           SwordSound(
             asset: 'audio/gathering_wrong_pair.wav',
             volume: .42,
             mixWithOthers: true,
           );
  NoahMatchingModel model;
  final VoidCallback? onContinue;
  double _completionTime = 0;
  bool _continued = false;
  double get completionFade =>
      onContinue == null ? 0 : ((_completionTime - 1.2) / 1.0).clamp(0.0, 1.0);
  final SwordSound music, errorSound;
  final _ownedArt = <Sprite>[];
  List<List<List<Sprite>>> _frames = [];
  Sprite? _background, _idleNoah, _leftNoah, _rightNoah;
  bool paused = false,
      _backgrounded = false,
      _disposed = false,
      _playing = false;
  double _entry = 0;
  bool intro = true;
  int _hoveredCard = -1;
  int get hoveredCard =>
      !intro &&
          !paused &&
          !_backgrounded &&
          !_disposed &&
          model.phase == NoahMatchPhase.choosing
      ? _hoveredCard
      : -1;
  String? get hoveredFact =>
      hoveredCard < 0 ? null : model.cards[hoveredCard].species.funFact;

  @override
  void onPointerMove(PointerMoveEvent event) {
    super.onPointerMove(event);
    _hoveredCard = -1;
    for (var i = 0; i < model.cards.length; i++) {
      if (cardBounds(i).contains(event.localPosition.toOffset())) {
        _hoveredCard = i;
        break;
      }
    }
  }

  @override
  void onHoverExit() => _hoveredCard = -1;
  @override
  void onHoverCancel() => _hoveredCard = -1;

  Rect? get factBounds {
    if (hoveredCard < 0) return null;
    final width = math.min(340.0, size.x - 24);
    final card = cardBounds(hoveredCard);
    return Rect.fromLTWH(
      (card.center.dx - width / 2).clamp(12.0, size.x - width - 12),
      stage.bottom - 124,
      width,
      112,
    );
  }

  double _maxAspect(NoahAnimalCard animal) =>
      _frames[animal.species.index][animal.sex]
          .map((s) => s.srcSize.x / s.srcSize.y)
          .reduce(math.max);
  double get animalHeight {
    final aspect = math.max(
      _maxAspect(model.animal),
      _maxAspect(model.partner),
    );
    return math.min(
      stage.height * [.29, .50, .65, .32, .26, .22][model.animal.species.index],
      size.x * .31 / aspect,
    );
  }

  double get pairClearance => math.max(18, size.x * .035);
  double animalWidth(NoahAnimalCard animal) =>
      animalHeight * _maxAspect(animal);
  double get pairSpacing =>
      (animalWidth(model.animal) + animalWidth(model.partner)) / 2 +
      pairClearance;
  double get pairStopX => math.max(
    size.x * .27,
    12 + animalHeight * _maxAspect(model.partner) / 2 + pairSpacing,
  );
  double get departureEndX =>
      size.x + pairSpacing + animalHeight * _maxAspect(model.partner) / 2 + 16;
  Rect get introButton => MinigameScript.button(size.toSize());
  static const ink = Color(0xFF26362C),
      cream = Color(0xFFF4D79E),
      gold = Color(0xFFE6B85F);
  double get cardHeight =>
      math.min((size.y * .29).clamp(95, 175), (size.x - 48) / 3 * 1.35);
  double get drawerHeight => cardHeight + (size.y < 400 ? 48 : 62);
  Rect get stage => Rect.fromLTWH(0, 0, size.x, size.y - drawerHeight);
  Rect get pauseButton => Rect.fromLTWH(size.x - 90, 49, 78, 30);
  Rect get resumeButton => Rect.fromCenter(
    center: Offset(size.x / 2, size.y / 2 + 38),
    width: math.min(220, size.x - 56),
    height: 44,
  );
  Rect get replayButton => Rect.fromCenter(
    center: Offset(size.x / 2, stage.bottom + drawerHeight * .57),
    width: math.min(260, size.x - 40),
    height: 48,
  );
  Rect cardBounds(int index) {
    final w = math.min(200.0, (size.x - 48) / 3);
    final total = w * 3 + 24;
    return Rect.fromLTWH(
      (size.x - total) / 2 + index * (w + 12),
      stage.bottom + (size.y < 400 ? 34 : 42),
      w,
      cardHeight,
    );
  }

  @override
  Future<void> onLoad() async {
    final art = await Future.wait([
      for (final name in [
        'lionmove-clean.png',
        'elephants-clean.png',
        'giraffe-clean.png',
        'Deer.png',
        'sheep-walk.png',
        'Bird.png',
        'ramp.png',
        'noahpoint-clean.png',
      ])
        loadKeyedArt(name),
    ]);
    if (_disposed) {
      for (final s in art) {
        s.image.dispose();
      }
      return;
    }
    _ownedArt.addAll(art);
    _frames = gatheringAnimalFrames(art);
    _background = art[6];
    final sheet = art[7].image;
    Sprite pose(Rect rect) => Sprite(
      sheet,
      srcPosition: Vector2(
        rect.left / 1376 * sheet.width,
        rect.top / 768 * sheet.height,
      ),
      srcSize: Vector2(
        rect.width / 1376 * sheet.width,
        rect.height / 768 * sheet.height,
      ),
    );
    _idleNoah = pose(const Rect.fromLTWH(75, 65, 185, 320));
    _leftNoah = pose(const Rect.fromLTWH(910, 65, 220, 320));
    _rightNoah = pose(const Rect.fromLTWH(75, 435, 185, 320));
  }

  @override
  void onMount() {
    super.onMount();
    _playMusic();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size.setFrom(size);
  }

  void _playMusic() {
    if (_disposed || _backgrounded || paused || _playing || _continued) return;
    _playing = true;
    unawaited(music.play());
  }

  void _stopMusic() {
    if (_playing) {
      _playing = false;
      unawaited(music.stop());
    }
    unawaited(errorSound.stop());
  }

  void pauseAudio() {
    _hoveredCard = -1;
    _backgrounded = true;
    _stopMusic();
  }

  void resumeAudio() {
    _backgrounded = false;
    _playMusic();
  }

  void disposeScene() {
    if (_disposed) return;
    _disposed = true;
    unawaited(music.dispose());
    unawaited(errorSound.dispose());
    for (final s in _ownedArt) {
      s.image.dispose();
    }
    _ownedArt.clear();
  }

  @override
  void onRemove() {
    disposeScene();
    super.onRemove();
  }

  void restart() {
    _completionTime = 0;
    _continued = false;
    unawaited(music.setGain(1));
    _hoveredCard = -1;
    model = NoahMatchingModel();
    _entry = 0;
    intro = true;
    paused = false;
    unawaited(errorSound.stop());
    _playMusic();
  }

  @override
  void update(double dt) {
    if (_disposed || _backgrounded || paused) return;
    _entry += math.min(dt, .25);
    if (!intro) model.update(dt);
    if (model.phase != NoahMatchPhase.choosing) _hoveredCard = -1;
    if (model.complete && onContinue != null && !_continued) {
      _completionTime += math.min(dt, .25);
      unawaited(music.setGain(1 - completionFade));
      if (_completionTime >= 2.2) {
        _continued = true;
        _stopMusic();
        onContinue!();
      }
    }
  }

  void choose(int index) {
    if (_disposed || _backgrounded || paused || intro) return;
    if (model.choose(index) == NoahCardResult.wrong) {
      unawaited(errorSound.play());
    }
  }

  void tapAt(Offset p) {
    if (_disposed || _backgrounded) return;
    if (model.complete && onContinue != null) return;
    if (intro) {
      if (introButton.contains(p)) {
        UiClickSound.play();
        intro = false;
      }
      return;
    }
    if (paused) {
      if (resumeButton.contains(p)) {
        UiClickSound.play();
        paused = false;
        _playMusic();
      }
      return;
    }
    if (pauseButton.contains(p)) {
      UiClickSound.play();
      _hoveredCard = -1;
      paused = true;
      _stopMusic();
      return;
    }
    if (model.complete) {
      if (replayButton.contains(p)) {
        UiClickSound.play();
        restart();
      }
      return;
    }
    for (var i = 0; i < 3; i++) {
      if (cardBounds(i).contains(p)) {
        choose(i);
        return;
      }
    }
  }

  @override
  void onTapUp(TapUpEvent event) => tapAt(event.localPosition.toOffset());
  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (_disposed || _backgrounded || event is! KeyDownEvent) return true;
    if (model.complete && onContinue != null) return false;
    if (intro) {
      if (event.logicalKey == LogicalKeyboardKey.enter) intro = false;
      return false;
    }
    final keys = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
    ];
    final index = keys.indexOf(event.logicalKey);
    if (index >= 0) {
      choose(index);
      return false;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (paused) {
        paused = false;
        _playMusic();
      } else if (model.complete) {
        restart();
      }
      return false;
    }
    return true;
  }

  void _text(
    Canvas canvas,
    String value,
    Rect area,
    double font,
    Color color, {
    bool center = true,
  }) {
    final text = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'PixelifySans',
          fontSize: font,
          color: color,
          height: 1.1,
        ),
      ),
      textAlign: center ? TextAlign.center : TextAlign.left,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: area.width, maxWidth: area.width);
    text.paint(canvas, Offset(area.left, area.top));
    text.dispose();
  }

  void _panel(Canvas canvas, Rect rect, Color fill, {Color border = gold}) {
    canvas.drawRect(
      rect.translate(0, 4),
      Paint()..color = const Color(0x6618211B),
    );
    canvas.drawRect(rect, Paint()..color = border);
    canvas.drawRect(rect.deflate(3), Paint()..color = fill);
    canvas.drawRect(
      rect.deflate(6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = border.withValues(alpha: .5),
    );
  }

  void _button(Canvas canvas, Rect rect, String label) {
    _panel(canvas, rect, cream);
    _text(
      canvas,
      label,
      Rect.fromLTWH(rect.left + 8, rect.center.dy - 10, rect.width - 16, 24),
      18,
      ink,
    );
  }

  Sprite _animalSprite(NoahAnimalCard animal, {bool walking = false}) {
    final frames = _frames[animal.species.index][animal.sex];
    return frames[walking ? (model.elapsed / .17).floor() % frames.length : 0];
  }

  double _boardingOpacity(NoahAnimalCard animal, double x) {
    final halfWidth = animalHeight * _maxAspect(animal) / 2;
    return ((size.x + halfWidth - x) / math.max(1.0, halfWidth)).clamp(
      0.0,
      1.0,
    );
  }

  void _drawFact(Canvas canvas) {
    final box = factBounds;
    if (box == null) return;
    final species = model.cards[hoveredCard].species;
    _panel(canvas, box, cream);
    _text(
      canvas,
      'FUN FACT / ${species.label.toUpperCase()}',
      Rect.fromLTWH(box.left + 12, box.top + 12, box.width - 24, 24),
      15,
      ink,
    );
    _text(
      canvas,
      species.funFact,
      Rect.fromLTWH(box.left + 14, box.top + 39, box.width - 28, 64),
      18,
      ink,
      center: false,
    );
    canvas.drawRect(
      cardBounds(hoveredCard).inflate(2),
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _animal(
    Canvas canvas,
    NoahAnimalCard animal,
    Offset feet,
    double height, {
    bool walking = false,
    double opacity = 1,
  }) {
    final sprite = _animalSprite(animal, walking: walking);
    final bob =
        math.sin(model.elapsed * (walking ? 12 : 2)) *
        height *
        (walking ? .012 : .004);
    sprite.render(
      canvas,
      position: Vector2(feet.dx, feet.dy + bob),
      size: Vector2(height * sprite.srcSize.x / sprite.srcSize.y, height),
      anchor: Anchor.bottomCenter,
      overridePaint: Paint()
        ..filterQuality = FilterQuality.none
        ..color = Color.fromRGBO(255, 255, 255, opacity),
    );
  }

  @override
  void render(Canvas canvas) {
    if (_disposed || _background == null) return;
    // Keep the supplied ramp visible when the viewport is narrow.
    final image = _background!.image;
    final fitted = applyBoxFit(
      BoxFit.cover,
      Size(image.width.toDouble(), image.height.toDouble()),
      stage.size,
    );
    final source = Alignment.bottomRight.inscribe(
      fitted.source,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
    );
    canvas.drawImageRect(
      image,
      source,
      stage,
      Paint()..filterQuality = FilterQuality.low,
    );
    double imageX(double x) =>
        (x / 1376 * image.width - source.left) / source.width * stage.width;
    double imageY(double y) =>
        (y / 768 * image.height - source.top) / source.height * stage.height;
    final floor = imageY(650);
    final rampStart = imageX(1050),
        rampEnd = imageX(1340),
        rampTop = imageY(480);
    final noahX = (rampStart - size.x * .10)
        .clamp(size.x * (size.x < 450 ? .64 : .51), size.x * .66)
        .toDouble();
    final noahHeight = math.min(stage.height * .49, size.x * .40);
    final stopX = pairStopX;
    var animalX = stopX, animalY = floor;
    var walking = false, opacity = 1.0;
    if (model.phase == NoahMatchPhase.entering) {
      final t = (model.phaseTime / NoahMatchingModel.entranceDuration).clamp(
        0.0,
        1.0,
      );
      animalX =
          -size.x * .2 +
          (stopX + size.x * .2) * Curves.easeOutCubic.transform(t);
      walking = true;
    } else if (model.phase == NoahMatchPhase.departing) {
      final t = (model.phaseTime / NoahMatchingModel.departureDuration).clamp(
        0.0,
        1.0,
      );
      animalX = stopX + (departureEndX - stopX) * t;
      final climb = ((animalX - rampStart) / math.max(1, rampEnd - rampStart))
          .clamp(0.0, 1.0);
      animalY = floor + (rampTop - floor) * climb;
      walking = true;
      opacity = _boardingOpacity(model.animal, animalX);
    }
    canvas.save();
    canvas.clipRect(stage);
    final noah = model.phase == NoahMatchPhase.entering
        ? _idleNoah!
        : model.pointsRight
        ? _rightNoah!
        : _leftNoah!;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(noahX, floor),
        width: noahHeight * .42,
        height: 10,
      ),
      Paint()..color = const Color(0x44203020),
    );
    canvas.save();
    canvas.translate(noahX, floor);
    if (model.phase == NoahMatchPhase.entering) canvas.scale(-1, 1);
    noah.render(
      canvas,
      size: Vector2(noahHeight * noah.srcSize.x / noah.srcSize.y, noahHeight),
      anchor: Anchor.bottomCenter,
      overridePaint: Paint()..filterQuality = FilterQuality.none,
    );
    canvas.restore();
    if (!model.complete && !intro) {
      final h = animalHeight;
      if (model.partnerVisible) {
        final gap = pairSpacing;
        var partnerX = animalX - gap;
        var partnerY = floor;
        if (model.phase == NoahMatchPhase.matched) {
          partnerX =
              -size.x * .2 +
              (stopX - gap + size.x * .2) *
                  Curves.easeOutCubic.transform(model.partnerArrivalProgress);
        } else {
          final climb =
              ((partnerX - rampStart) / math.max(1, rampEnd - rampStart)).clamp(
                0.0,
                1.0,
              );
          partnerY = floor + (rampTop - floor) * climb;
        }
        _animal(
          canvas,
          model.partner,
          Offset(partnerX, partnerY),
          h,
          walking: true,
          opacity: model.phase == NoahMatchPhase.departing
              ? _boardingOpacity(model.partner, partnerX)
              : 1,
        );
      }
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(animalX, animalY),
          width: h * .7,
          height: 8,
        ),
        Paint()..color = Color.fromRGBO(20, 40, 20, .24 * opacity),
      );
      _animal(
        canvas,
        model.animal,
        Offset(animalX, animalY),
        h,
        walking: walking,
        opacity: opacity,
      );
      if (model.phase == NoahMatchPhase.pointing ||
          model.phase == NoahMatchPhase.choosing) {
        final label = Rect.fromCenter(
          center: Offset(stopX, floor + 13),
          width: math.min(130, size.x * .38),
          height: 23,
        );
        canvas.drawRect(label, Paint()..color = const Color(0xE626362C));
        _text(
          canvas,
          model.animal.species.label,
          Rect.fromLTWH(label.left, label.top + 3, label.width, 20),
          14,
          cream,
        );
      }
    }
    canvas.restore();
    // Compact HUD; the rest of the meadow remains visible.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.x, 43),
      Paint()..color = const Color(0xD926362C),
    );
    _text(
      canvas,
      "NOAH'S ANIMAL MATCH",
      Rect.fromLTWH(52, 10, size.x - 104, 26),
      size.x < 450 ? 16 : 22,
      cream,
    );
    final count = Rect.fromLTWH(12, 49, 138, 28);
    canvas.drawRect(count, Paint()..color = const Color(0xDC26362C));
    _text(
      canvas,
      'Matches: ${model.matchedCount}/6',
      Rect.fromLTWH(16, 55, 130, 22),
      16,
      cream,
    );
    canvas.drawRect(pauseButton, Paint()..color = const Color(0xDC26362C));
    _text(canvas, 'PAUSE', pauseButton.translate(0, 6), 14, cream);
    _drawer(canvas);
    _drawFact(canvas);
    if (intro) {
      MinigameScript.render(
        canvas,
        size.toSize(),
        MinigameScript.matching,
        reference: MinigameScript.matchingReference,
      );
    }
    if (paused) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = const Color(0xC018291F),
      );
      final box = Rect.fromCenter(
        center: Offset(size.x / 2, size.y / 2),
        width: math.min(400, size.x - 32),
        height: 170,
      );
      _panel(canvas, box, ink);
      _text(
        canvas,
        'TAKE A BREATH',
        Rect.fromLTWH(box.left + 12, box.top + 22, box.width - 24, 32),
        24,
        cream,
      );
      _button(canvas, resumeButton, 'RESUME');
    }
    if (_entry < .8) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(0, 0, 0, (1 - _entry / .8).clamp(0, 1)),
      );
    }
    if (completionFade > 0) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(0, 0, 0, completionFade),
      );
    }
  }

  void _drawer(Canvas canvas) {
    final panel = Rect.fromLTWH(0, stage.bottom, size.x, drawerHeight);
    canvas.drawRect(panel, Paint()..color = ink);
    canvas.drawRect(
      Rect.fromLTWH(0, stage.bottom, size.x, 3),
      Paint()..color = gold,
    );
    final success = model.pointsRight;
    _text(
      canvas,
      model.message,
      Rect.fromLTWH(12, stage.bottom + 10, size.x - 24, 28),
      size.x < 450 ? 16 : 20,
      model.wrongTime > 0
          ? const Color(0xFFFFA16F)
          : success
          ? const Color(0xFFD6ED9F)
          : cream,
    );
    if (model.complete) {
      if (onContinue == null) {
        _button(canvas, replayButton, 'PLAY AGAIN');
      } else {
        _text(canvas, 'Entering the Ark...', replayButton, 20, cream);
      }
      return;
    }
    if (!model.cardsVisible) {
      _text(
        canvas,
        model.phase == NoahMatchPhase.departing
            ? 'Onward to the Ark...'
            : 'Watch Noah. The cards will appear when the animal stops.',
        Rect.fromLTWH(24, stage.bottom + drawerHeight * .52, size.x - 48, 55),
        size.x < 450 ? 14 : 18,
        const Color(0xFFBCCCAB),
      );
      return;
    }
    for (var i = 0; i < 3; i++) {
      final reveal = model.phase == NoahMatchPhase.matched
          ? 1.0
          : ((model.phaseTime - i * .16) / .35).clamp(0.0, 1.0);
      if (reveal <= 0) continue;
      var rect = cardBounds(i)
          .translate(0, (1 - Curves.easeOutCubic.transform(reveal)) * 12);
      final wrong = model.wrongIndex == i && model.wrongTime > 0;
      if (wrong) rect = rect.translate(math.sin(model.wrongTime * 55) * 4, 0);
      canvas.saveLayer(
        rect.inflate(8),
        Paint()
          ..color = Color.fromRGBO(
            255,
            255,
            255,
            reveal * (model.rejected.contains(i) ? .55 : 1),
          ),
      );
      final selected = model.selectedIndex == i;
      _panel(
        canvas,
        rect,
        selected ? const Color(0xFFF5E4A5) : cream,
        border: wrong
            ? const Color(0xFFDB794F)
            : selected
            ? const Color(0xFFD5F18B)
            : gold,
      );
      final c = model.cards[i];
      final sprite = _animalSprite(c);
      final h = math.min(
        rect.height - 43,
        (rect.width - 20) * sprite.srcSize.y / sprite.srcSize.x,
      );
      _animal(
        canvas,
        c,
        Offset(rect.center.dx, rect.top + rect.height - 29),
        h,
      );
      _text(
        canvas,
        c.species.label,
        Rect.fromLTWH(rect.left + 4, rect.bottom - 22, rect.width - 8, 20),
        size.x < 450 ? 13 : 16,
        ink,
      );
      canvas.restore();
    }
  }
}
