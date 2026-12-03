import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'gathering_model.dart';
import 'genesis_music.dart';
import 'keyed_art.dart';
import 'minigame_script.dart';
import 'sword_sound.dart';
import 'ui_click_sound.dart';

/// Collect timber and construct the Ark before Noah's animal-card game.
class GatheringGame extends PositionComponent
    with TapCallbacks, KeyboardHandler {
  GatheringGame({SwordSound? music, this.onContinue})
    : music =
          music ??
          SwordSound(asset: GenesisMusic.hopefulAsset, volume: .24, loop: true);
  GatheringModel model = GatheringModel();
  final VoidCallback? onContinue;
  bool _continued = false;
  final SwordSound music;
  final _ownedArt = <Sprite>[];
  final _stages = <Sprite>[];
  final _workers = <Sprite>[];
  final _walkers = <Sprite>[];
  double _walkTime = 0;
  Sprite? _noah;
  bool intro = true, paused = false;
  bool scriptIntro = true;
  bool _backgrounded = false, _musicPlaying = false, _disposed = false;
  double _time = 0, _victoryTime = 0, _viewX = 10, _viewY = 6;
  Set<LogicalKeyboardKey> _keys = {};
  final _touchMoves = <int, Offset>{};
  static const ink = Color(0xFF162C29),
      cream = Color(0xFFFFEBC3),
      gold = Color(0xFFE3B966);
  bool get tall => size.x < 450;
  double get tile =>
      math.max(32, math.min((size.x - 24) / 20, (size.y - 148) / 12));
  Rect get field {
    final w = math.min(size.x - 24, tile * 20);
    final h = math.min(math.max(1.0, size.y - 148), tile * 12);
    return Rect.fromLTWH((size.x - w) / 2, 66, w, h);
  }

  double get cameraX => (_viewX - field.width / tile / 2).clamp(
    0.0,
    math.max(0, 20 - field.width / tile),
  );
  double get cameraY => (_viewY - field.height / tile / 2).clamp(
    0.0,
    math.max(0, 12 - field.height / tile),
  );
  bool get canPan =>
      field.width < tile * 20 - 1 || field.height < tile * 12 - 1;
  Offset worldToScreen(double x, double y) => Offset(
    field.left + (x - cameraX) * tile,
    field.top + (y - cameraY) * tile,
  );
  Rect get miniMap => Rect.fromLTWH(size.x - 112, size.y - 73, 100, 60);
  Rect get pauseButton => Rect.fromLTWH(size.x - 82, 35, 70, 25);
  Rect? get bridgeHintBounds {
    if (model.bridgeRepaired) return null;
    final p = worldToScreen(8.5, 6.5);
    if (!field.contains(p)) return null;
    return Rect.fromCenter(
      center: Offset(
        p.dx.clamp(field.left + 74, field.right - 74).toDouble(),
        (p.dy + 30).clamp(field.top + 12, field.bottom - 12).toDouble(),
      ),
      width: 148,
      height: 24,
    );
  }

  Rect movementButton(int index) =>
      Rect.fromLTWH(12 + index * 44, size.y - 39, 38, 30);
  static const movementDirections = [
    Offset(-1, 0),
    Offset(0, -1),
    Offset(0, 1),
    Offset(1, 0),
  ];
  Rect get beginButton => intro && scriptIntro
      ? MinigameScript.button(size.toSize())
      : Rect.fromCenter(
          center: Offset(size.x / 2, size.y / 2 + 69),
          width: math.min(260, size.x - 64),
          height: 46,
        );

  @override
  Future<void> onLoad() async {
    final art = await Future.wait([
      loadKeyedArt('ark-clean.png'),
      loadKeyedArt('noahstatic-clean.png'),
      loadKeyedArt('build-noah-clean.png'),
      loadKeyedArt('walkingnoah-clean.png'),
    ]);
    if (_disposed) {
      for (final s in art) {
        s.image.dispose();
      }
      return;
    }
    _ownedArt.addAll(art);
    _noah = art[1];
    final image = art[0].image;
    for (var i = 0; i < 8; i++) {
      _stages.add(
        Sprite(
          image,
          srcPosition: Vector2(
            i % 4 * image.width / 4,
            i ~/ 4 * image.height / 2,
          ),
          srcSize: Vector2(image.width / 4, image.height / 2),
        ),
      );
    }
    final worker = art[2].image;
    for (final origin in [60.0, 335.0, 610.0]) {
      _workers.add(
        Sprite(
          worker,
          srcPosition: Vector2(
            origin / 1679 * worker.width,
            worker.height * 60 / 937,
          ),
          srcSize: Vector2(
            280 / 1679 * worker.width,
            worker.height * 408.5 / 937,
          ),
        ),
      );
    }
    // The top row is one consistent right-facing walk cycle. Its frames are
    // offset inside the sheet, so use fixed-size crops with aligned feet.
    final walking = art[3].image;
    for (final origin in [70.0, 290.0, 510.0, 725.0, 945.0, 1165.0]) {
      _walkers.add(
        Sprite(
          walking,
          srcPosition: Vector2(
            origin / 1376 * walking.width,
            65 / 768 * walking.height,
          ),
          srcSize: Vector2(
            205 / 1376 * walking.width,
            320 / 768 * walking.height,
          ),
        ),
      );
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size.setFrom(size);
  }

  void begin() {
    scriptIntro = false;
    intro = false;
    paused = false;
    _viewX = model.x;
    _viewY = model.y;
    _playMusic();
  }

  void restart() {
    _continued = false;
    model = GatheringModel();
    _walkTime = 0;
    _victoryTime = 0;
    _keys = {};
    _touchMoves.clear();
    _viewX = 10;
    _viewY = 6;
    begin();
  }

  void _finish() {
    if (onContinue == null) {
      restart();
    } else if (!_continued) {
      _continued = true;
      _stopMusic();
      onContinue!();
    }
  }

  void _playMusic() {
    if (_disposed || _backgrounded || paused || intro || _musicPlaying) return;
    _musicPlaying = true;
    unawaited(music.play());
  }

  void pauseAudio() {
    _backgrounded = true;
    _keys = {};
    _touchMoves.clear();
    _stopMusic();
  }

  void resumeAudio() {
    _backgrounded = false;
    _playMusic();
  }

  void _stopMusic() {
    if (_musicPlaying) {
      _musicPlaying = false;
      unawaited(music.stop());
    }
  }

  void disposeScene() {
    if (_disposed) return;
    _disposed = true;
    _keys = {};
    _touchMoves.clear();
    unawaited(music.dispose());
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

  @override
  void update(double dt) {
    if (_disposed || _backgrounded || paused) return;
    _time += dt;
    if (intro) return;
    if (model.won) {
      _victoryTime += dt;
      return;
    }
    var dx = 0.0, dy = 0.0;
    if (_keys.contains(LogicalKeyboardKey.keyA) ||
        _keys.contains(LogicalKeyboardKey.arrowLeft)) {
      dx--;
    }
    if (_keys.contains(LogicalKeyboardKey.keyD) ||
        _keys.contains(LogicalKeyboardKey.arrowRight)) {
      dx++;
    }
    if (_keys.contains(LogicalKeyboardKey.keyW) ||
        _keys.contains(LogicalKeyboardKey.arrowUp)) {
      dy--;
    }
    if (_keys.contains(LogicalKeyboardKey.keyS) ||
        _keys.contains(LogicalKeyboardKey.arrowDown)) {
      dy++;
    }
    for (final direction in _touchMoves.values) {
      dx += direction.dx;
      dy += direction.dy;
    }
    model.update(dt, moveX: dx, moveY: dy);
    _walkTime = model.moving ? _walkTime + math.min(dt, .25) : 0;
    if (model.moving) {
      _viewX = model.x;
      _viewY = model.y;
    }
  }

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (_disposed || _backgrounded) return true;
    _keys = intro || paused || model.won ? {} : Set.of(keysPressed);
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        (intro || paused || model.won)) {
      if (intro && scriptIntro) {
        scriptIntro = false;
        return false;
      }
      model.won ? _finish() : begin();
      return false;
    }
    return !{
      LogicalKeyboardKey.keyW,
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyS,
      LogicalKeyboardKey.keyD,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
    }.contains(event.logicalKey);
  }

  Offset woodTapPoint(GatheringWood wood) => worldToScreen(wood.x, wood.y - .3);
  @override
  void onTapDown(TapDownEvent event) {
    if (_disposed || _backgrounded || intro || paused || model.won) return;
    final p = event.localPosition.toOffset();
    for (var i = 0; i < 4; i++) {
      if (movementButton(i).contains(p)) {
        _touchMoves[event.pointerId] = movementDirections[i];
        return;
      }
    }
    if (field.contains(p)) _strikeAt(p);
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    _touchMoves.remove(event.pointerId);
  }

  @override
  void onTapUp(TapUpEvent event) {
    _touchMoves.remove(event.pointerId);
    tapAt(event.localPosition.toOffset(), worldAction: false);
  }

  void _strikeAt(Offset p) {
    if (bridgeHintBounds?.contains(p) ?? false) {
      model.interact(8.5, 6.5);
      return;
    }
    model.interact(
      (p.dx - field.left) / tile + cameraX,
      (p.dy - field.top) / tile + cameraY,
    );
  }

  void tapAt(Offset p, {bool worldAction = true}) {
    if (_disposed || _backgrounded) return;
    if (intro || paused || model.won) {
      if (beginButton.contains(p)) {
        UiClickSound.play();
        if (intro && scriptIntro) {
          scriptIntro = false;
          return;
        }
        model.won ? _finish() : begin();
      }
      return;
    }
    if (pauseButton.contains(p)) {
      UiClickSound.play();
      paused = true;
      _keys = {};
      _touchMoves.clear();
      _stopMusic();
      return;
    }
    if (miniMap.contains(p)) {
      _viewX = (p.dx - miniMap.left) / miniMap.width * 20;
      _viewY = (p.dy - miniMap.top) / miniMap.height * 12;
      return;
    }
    if (worldAction && field.contains(p)) _strikeAt(p);
  }

  void _text(
    Canvas canvas,
    String value,
    Offset p,
    double font,
    Color color, {
    double? width,
    bool center = false,
  }) {
    final text =
        TextPainter(
          text: TextSpan(
            text: value,
            style: TextStyle(
              fontFamily: 'PixelifySans',
              fontSize: font,
              color: color,
              height: 1.1,
            ),
          ),
          textDirection: TextDirection.ltr,
          textAlign: center ? TextAlign.center : TextAlign.left,
        )..layout(
          minWidth: center ? (width ?? 0) : 0,
          maxWidth: width ?? double.infinity,
        );
    text.paint(canvas, p);
    text.dispose();
  }

  void _button(Canvas canvas, Rect bounds, String label) {
    canvas.drawRect(
      bounds.translate(0, 3),
      Paint()..color = const Color(0xFF0B1918),
    );
    canvas.drawRect(bounds, Paint()..color = gold);
    canvas.drawRect(
      bounds.deflate(3),
      Paint()..color = const Color(0xFFF4D79E),
    );
    _text(
      canvas,
      label,
      Offset(bounds.left + 4, bounds.center.dy - 8),
      size.x < 600 ? 14 : 18,
      ink,
      width: bounds.width - 8,
      center: true,
    );
  }

  @override
  void render(Canvas canvas) {
    if (_disposed || _noah == null) return;
    canvas.drawRect(Offset.zero & size.toSize(), Paint()..color = ink);
    canvas.drawRect(field.inflate(3), Paint()..color = const Color(0xFFB79B66));
    canvas.save();
    canvas.clipRect(field);
    canvas.translate(field.left - cameraX * tile, field.top - cameraY * tile);
    canvas.scale(tile);
    _terrain(canvas);
    _drawArk(canvas);
    for (final pile in model.wood.where(
      (w) => w.state == WoodState.available,
    )) {
      canvas.save();
      canvas.translate(pile.x, pile.y);
      _drawWood(canvas);
      canvas.restore();
    }
    _drawNoah(canvas);
    canvas.restore();
    final bridgeHint = bridgeHintBounds;
    if (bridgeHint != null) {
      canvas.drawRect(bridgeHint, Paint()..color = ink);
      _text(
        canvas,
        model.phase == GatheringPhase.repairing
            ? 'REPAIRING...'
            : 'REPAIR: 2 WOOD',
        Offset(bridgeHint.left, bridgeHint.top + 4),
        14,
        gold,
        width: 148,
        center: true,
      );
    }
    if (model.buildProgress == 0) {
      final p = worldToScreen(3.2, 2.5);
      if (field.contains(p)) {
        _text(
          canvas,
          'ARK SITE',
          p - const Offset(55, 0),
          16,
          cream,
          width: 110,
          center: true,
        );
      }
    }
    if (model.pickupGlow > 0) {
      final p = worldToScreen(model.x, model.y - 2.1);
      if (field.contains(p)) {
        canvas.drawRect(
          Rect.fromLTWH(p.dx - 45, p.dy, 90, 24),
          Paint()..color = ink,
        );
        _text(
          canvas,
          '+1 WOOD',
          Offset(p.dx - 45, p.dy + 3),
          16,
          gold,
          width: 90,
          center: true,
        );
      }
    }
    _hud(canvas);
    _drawMiniMap(canvas);
    if (intro || paused || (model.won && _victoryTime > .6)) _dialog(canvas);
    if (_time < 1.2) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(0, 0, 0, (1 - _time / 1.2).clamp(0, 1)),
      );
    }
  }

  void _drawArk(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTWH(.2, 1.6, 6, 3.7),
      Paint()..color = const Color(0x33966B40),
    );
    for (final p in [
      const Offset(.4, 1),
      const Offset(5.9, 1),
      const Offset(.4, 4.8),
      const Offset(5.9, 4.8),
    ]) {
      canvas.drawRect(
        Rect.fromLTWH(p.dx, p.dy, .13, .4),
        Paint()..color = const Color(0xFFB89960),
      );
    }
    final units = model.buildProgress * 8;
    if (units <= 0) return;
    void drawStage(int i, double alpha) {
      _stages[i].render(
        canvas,
        position: Vector2(GatheringModel.arkX, GatheringModel.arkY),
        size: Vector2.all(GatheringModel.arkSize),
        overridePaint: Paint()
          ..filterQuality = FilterQuality.none
          ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0, 1)),
      );
    }

    final step = units.floor();
    final fraction = units - step;
    final blend = Curves.easeInOut.transform(fraction);
    if (step == 0) {
      drawStage(0, blend);
    } else {
      drawStage(math.min(7, step - 1), step == 8 ? 1 : 1 - blend);
      if (step < 8 && blend > 0) drawStage(step, blend);
    }
    if (model.phase == GatheringPhase.building) {
      for (var i = 0; i < 8; i++) {
        final t = (model.phaseTime * .8 + i * .17) % 1;
        canvas.drawRect(
          Rect.fromLTWH(1 + i * .55, 4.7 - t * 1.2, .06, .06),
          Paint()..color = Color.fromRGBO(250, 219, 139, (1 - t) * .7),
        );
      }
    }
  }

  /// Small pixel-style timber bundles share the meadow's code-drawn palette.
  void _drawWood(Canvas canvas, {double scale = 1}) {
    canvas.save();
    canvas.scale(scale);
    final paint = Paint()..isAntiAlias = false;
    canvas.drawOval(
      const Rect.fromLTWH(-.8, -.12, 1.6, .3),
      paint..color = const Color(0x44202016),
    );
    for (final offset in [
      const Offset(-.68, -.37),
      const Offset(-.57, -.61),
      const Offset(-.45, -.28),
    ]) {
      final r = Rect.fromLTWH(offset.dx, offset.dy, 1.12, .25);
      canvas.drawRect(r.inflate(.035), paint..color = const Color(0xFF4D3021));
      canvas.drawRect(r, paint..color = const Color(0xFF996039));
      canvas.drawRect(
        Rect.fromLTWH(r.left, r.top, .95, .055),
        paint..color = const Color(0xFFC48D50),
      );
      canvas.drawRect(
        Rect.fromLTWH(r.left + .2, r.top + .15, .65, .035),
        paint..color = const Color(0xFF694127),
      );
      final end = Rect.fromLTWH(r.right - .12, r.top, .25, .25);
      canvas.drawOval(end, paint..color = const Color(0xFFE3BB7D));
      canvas.drawOval(
        end.deflate(.065),
        paint..color = const Color(0xFF9C6A3C),
      );
      canvas.drawOval(end.deflate(.09), paint..color = const Color(0xFFE3BB7D));
    }
    canvas.restore();
  }

  void _drawNoah(Canvas canvas) {
    final building = model.phase == GatheringPhase.building;
    final swinging = model.phase == GatheringPhase.swinging;
    final working =
        building || swinging || model.phase == GatheringPhase.repairing;
    final frame = swinging
        ? (model.phaseTime < .12
              ? 0
              : model.phaseTime < GatheringModel.impactTime
              ? 1
              : 2)
        : (model.phaseTime / .2).floor() % _workers.length;
    final sprite = working
        ? _workers[frame]
        : model.moving
        ? _walkers[(_walkTime / .13).floor() % _walkers.length]
        : _noah!;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(model.x, model.y), width: .8, height: .22),
      Paint()..color = const Color(0x44202016),
    );
    canvas.save();
    canvas.translate(model.x, model.y);
    canvas.scale(building ? -1 : model.facing, 1);
    sprite.render(
      canvas,
      size: Vector2(1.8 * sprite.srcSize.x / sprite.srcSize.y, 1.8),
      anchor: Anchor.bottomCenter,
      overridePaint: Paint()..filterQuality = FilterQuality.none,
    );
    if (model.carrying && !working) {
      canvas.translate(.1, -.65);
      _drawWood(canvas, scale: .7);
    }
    canvas.restore();
  }

  void _terrain(Canvas canvas) {
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < 12; y++) {
      for (var x = 0; x < 20; x++) {
        final hash = (x * 31 + y * 17) % 5;
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
          paint
            ..color = Color(
              [
                0xFF617B43,
                0xFF647E46,
                0xFF607A43,
                0xFF657F47,
                0xFF5F7941,
              ][hash],
            ),
        );
        final path =
            y == GatheringModel.bridge.$2 && x > 7 ||
            (y == 6 && x < 8) ||
            (x == GatheringModel.worksite.$1 &&
                y == GatheringModel.worksite.$2);
        if (path) {
          canvas.drawRect(
            Rect.fromLTWH(x.toDouble(), y + .12, 1, .76),
            paint..color = const Color(0xFF9E9660),
          );
        }
        if ((x + y) % 3 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(x + .19, y + .7, .06, .17),
            paint..color = const Color(0xFF91A558),
          );
          canvas.drawRect(Rect.fromLTWH(x + .28, y + .65, .05, .2), paint);
        }
      }
    }
    canvas.drawRect(
      const Rect.fromLTWH(7.88, 0, 1.25, 12),
      paint..color = const Color(0xFF335F68),
    );
    canvas.drawRect(
      const Rect.fromLTWH(8.08, 0, .78, 12),
      paint..color = const Color(0xFF538D92),
    );
    for (var i = 0; i < 18; i++) {
      final y = (i * .75 + _time * .25) % 12;
      canvas.drawRect(
        Rect.fromLTWH(8.12 + (i % 2) * .35, y, .3, .035),
        paint..color = const Color(0xFF9BC1B4),
      );
    }
    const y = 6.0;
    if (model.bridgeRepaired) {
      canvas.drawRect(
        const Rect.fromLTWH(7.65, y + .03, 1.7, .94),
        paint..color = const Color(0xFF4D3829),
      );
    }
    for (var plank = 0; plank < 7; plank++) {
      final intact =
          plank == 0 ||
          plank == 6 ||
          model.bridgeRepaired ||
          (model.phase == GatheringPhase.repairing &&
              plank / 6 < model.repairProgress);
      if (!intact) continue;
      canvas.drawRect(
        Rect.fromLTWH(7.68 + plank * .24, y + .1, .2, .8),
        paint..color = const Color(0xFFCEAC72),
      );
    }
    if (!model.bridgeRepaired) {
      canvas.drawRect(
        const Rect.fromLTWH(7.72, 6.25, .32, .10),
        paint..color = const Color(0xFF745137),
      );
      canvas.drawRect(const Rect.fromLTWH(9.0, 6.65, .25, .10), paint);
    }
    for (final c in GatheringModel.rocks) {
      final x = c.$1.toDouble(), y = c.$2.toDouble();
      canvas.drawOval(
        Rect.fromLTWH(x - .04, y + .48, 1.13, .55),
        paint..color = const Color(0x55303A29),
      );
      final rock = Path()
        ..moveTo(x + .05, y + .78)
        ..lineTo(x + .18, y + .3)
        ..lineTo(x + .55, y + .05)
        ..lineTo(x + .91, y + .32)
        ..lineTo(x + 1, y + .8)
        ..close();
      canvas.drawPath(rock, paint..color = const Color(0xFF66746A));
      canvas.drawPath(
        Path()
          ..moveTo(x + .18, y + .3)
          ..lineTo(x + .55, y + .05)
          ..lineTo(x + .83, y + .36)
          ..lineTo(x + .37, y + .48)
          ..close(),
        paint..color = const Color(0xFFA6AA88),
      );
    }
    // Soft moving cloud shadows hint at the approaching rain.
    canvas.drawOval(
      Rect.fromLTWH((_time * .15) % 28 - 8, 7, 6, 2),
      Paint()..color = const Color(0x0C162C29),
    );
  }

  void _drawMiniMap(Canvas canvas) {
    canvas.drawRect(miniMap.inflate(2), Paint()..color = gold);
    canvas.drawRect(miniMap, Paint()..color = const Color(0xFF254339));
    final sx = miniMap.width / 20, sy = miniMap.height / 12;
    canvas.drawRect(
      Rect.fromLTWH(miniMap.left + 8 * sx, miniMap.top, sx, miniMap.height),
      Paint()..color = const Color(0xFF669A9C),
    );
    canvas.drawRect(
      Rect.fromLTWH(miniMap.left + 7.5 * sx, miniMap.top + 6 * sy, 2 * sx, sy),
      Paint()..color = model.bridgeRepaired ? gold : const Color(0xFFE49771),
    );
    canvas.drawRect(
      Rect.fromLTWH(miniMap.left, miniMap.top, 6 * sx, 4 * sy),
      Paint()..color = gold,
    );
    for (final pile in model.wood.where(
      (w) => w.state == WoodState.available,
    )) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(miniMap.left + pile.x * sx, miniMap.top + pile.y * sy),
          width: 4,
          height: 3,
        ),
        Paint()..color = cream,
      );
    }
    canvas.drawCircle(
      Offset(miniMap.left + model.x * sx, miniMap.top + model.y * sy),
      2.7,
      Paint()..color = const Color(0xFF9AE9EA),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        miniMap.left + cameraX * sx,
        miniMap.top + cameraY * sy,
        field.width / tile * sx,
        field.height / tile * sy,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xBBFFFFFF),
    );
  }

  void _hud(Canvas canvas) {
    _text(
      canvas,
      tall ? 'GATHER WOOD' : 'THE GATHERING  /  BUILD THE ARK',
      const Offset(52, 9),
      tall ? 18 : 22,
      cream,
      width: size.x - 104,
      center: true,
    );
    _text(
      canvas,
      'Bag: ${model.inventory}/${GatheringModel.carryCapacity}   Ark: ${(model.buildProgress * 100).floor()}%',
      const Offset(12, 39),
      tall ? 14 : 18,
      gold,
    );
    _text(
      canvas,
      'PAUSE',
      Offset(pauseButton.left, pauseButton.top + 4),
      14,
      gold,
      width: pauseButton.width,
      center: true,
    );
    _text(
      canvas,
      model.message,
      Offset(12, size.y - 73),
      tall ? 12 : 15,
      cream,
      width: size.x - 136,
    );
    for (var i = 0; i < 4; i++) {
      _button(canvas, movementButton(i), ['A', 'W', 'S', 'D'][i]);
    }
    if (size.x > 600) {
      _text(
        canvas,
        'WASD: move   Left click: strike / repair / build',
        Offset(200, size.y - 30),
        13,
        cream,
        width: size.x - 330,
      );
    }
  }

  void _dialog(Canvas canvas) {
    if (intro && scriptIntro) {
      MinigameScript.render(
        canvas,
        size.toSize(),
        MinigameScript.gathering,
        reference: MinigameScript.gatheringReference,
      );
      return;
    }
    canvas.drawRect(
      Offset.zero & size.toSize(),
      Paint()..color = const Color(0xCC0D2223),
    );
    final w = math.min(560.0, size.x - 36);
    final box = Rect.fromCenter(
      center: Offset(size.x / 2, size.y / 2),
      width: w,
      height: 232,
    );
    canvas.drawRect(box, Paint()..color = gold);
    canvas.drawRect(box.deflate(3), Paint()..color = ink);
    final title = model.won
        ? 'Ark Complete'
        : paused
        ? 'TAKE A BREATH'
        : 'GATHER WOOD';
    final body = model.won
        ? 'The Ark is built!\n${onContinue == null ? 'All eight loads of wood have been used.' : 'Next: help Noah choose each animal\'s matching card.'}'
        : paused
        ? 'Noah will wait for you.'
        : 'WASD / buttons: move Noah.\nLeft click wood to chop. Carry up to 4 wood.\nSave the last 2 wood to repair the bridge.\nLeft click the Ark site: 1 wood per build stage.';
    _text(
      canvas,
      title,
      Offset(box.left + 16, box.top + 16),
      size.x < 500 ? 23 : 28,
      gold,
      width: w - 32,
      center: true,
    );
    _text(
      canvas,
      body,
      Offset(box.left + 18, box.top + 54),
      size.x < 500 ? 14 : 17,
      cream,
      width: w - 36,
      center: true,
    );
    _button(
      canvas,
      beginButton,
      model.won
          ? (onContinue == null ? 'BUILD AGAIN' : 'NEXT GAME')
          : paused
          ? 'RESUME'
          : 'BEGIN GATHERING',
    );
    _text(
      canvas,
      'WASD / touch buttons: move  /  Left click or tap: strike',
      Offset(box.left + 10, box.bottom - 21),
      size.x < 500 ? 10 : 12,
      const Color(0xFFB8C8AC),
      width: w - 20,
      center: true,
    );
  }
}
