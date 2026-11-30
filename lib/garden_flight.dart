import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'creation_backdrop.dart';
import 'eden_exile.dart';
import 'keyed_art.dart';
import 'garden_storm.dart';
import 'dialogue_safe_area.dart';

/// A continuous rainy tracking shot, followed by clothing in Genesis 3:21.
class GardenFlight extends PositionComponent with DialogueSafeArea {
  GardenFlight({bool completed = false})
    : exile = EdenExile(completed: completed),
      _scene = completed ? clothingScene : -1,
      _sceneTime = completed ? 4 : 0,
      _travel = completed ? 9 : 0;
  int _scene;
  double _sceneTime;
  double _travel;
  final storm = GardenStorm();
  final EdenExile exile;
  static const exileScene = 33;
  static const clothingScene = 34;
  final _sheets = <Sprite>[];
  final _adam = <Sprite>[];
  final _eve = <Sprite>[];
  final _clothedAdam = <Sprite>[];
  final _clothedEve = <Sprite>[];
  final _lions = <Sprite>[];
  Sprite? _sadAdam;
  Sprite? _sadEve;
  Sprite? _dressedAdam;
  Sprite? _dressedEve;
  Sprite? _wasteland;
  static const clothingDuration = 3.0;
  bool get active => _scene >= 25;
  double get travelTime => _travel;
  int get runningFrame => (_travel * 4.5).floor() % 6;
  int get lionFrame => (_travel * 6).floor() % 6;
  double get clothingProgress =>
      _scene == clothingScene ? ((_sceneTime - 0.8) / 1.6).clamp(0.0, 1.0) : 0;
  bool get fullyClothed => clothingProgress >= 1;
  double get timeSinceClothed =>
      _scene == clothingScene ? math.max(0.0, _sceneTime - 2.4) : 0.0;
  bool get canLeaveScene => _scene == exileScene
      ? exile.complete
      : _sceneTime >= (_scene == clothingScene ? clothingDuration : 1.5);
  bool get isRunning =>
      _scene < exileScene ||
      (_scene == exileScene && exile.started && !exile.coupleCleared);
  bool get isSad => exile.angelArrived;
  bool get lionVisible => _scene < 32 || (_scene == 32 && _sceneTime < 2);
  double get lionX => _scene == 32
      ? 0.19 - _sceneTime * 0.25
      : 0.19 + math.sin(_travel * 0.8) * 0.015;

  void showScene(int scene) {
    if (_scene == scene) return;
    _scene = scene;
    _sceneTime = 0;
    // Leave the cave immediately, while Genesis 3:24 is still being narrated.
    if (scene == exileScene) exile.begin();
  }

  Sprite _crop(Sprite sheet, Rect rect) => Sprite(
    sheet.image,
    srcPosition: Vector2(
      rect.left / 2752 * sheet.image.width,
      rect.top / 1536 * sheet.image.height,
    ),
    srcSize: Vector2(
      rect.width / 2752 * sheet.image.width,
      rect.height / 1536 * sheet.image.height,
    ),
  );

  @override
  Future<void> onLoad() async {
    for (final name in [
      'adameverun-solid.png',
      'lionrun-solid.png',
      'adamwalking-solid.png',
      'evetalking-solid.png',
      'sadadameve-solid.png',
      'wasteland.png',
    ]) {
      _sheets.add(await loadKeyedArt(name));
    }
    _sadAdam = _crop(_sheets[2], const Rect.fromLTWH(160, 110, 270, 660));
    _sadEve = _crop(_sheets[3], const Rect.fromLTWH(2340, 145, 270, 630));
    final dressed = _sheets[4];
    Sprite portrait(double x, double y, double w, double h) => Sprite(
      dressed.image,
      srcPosition: Vector2(x * dressed.image.width, y * dressed.image.height),
      srcSize: Vector2(w * dressed.image.width, h * dressed.image.height),
    );
    _dressedAdam = portrait(.135, .235, .20, .715);
    _dressedEve = portrait(.69, .30, .19, .65);
    _wasteland = _sheets[5];
    await exile.load();
    // Keep the divider lines outside each crop.
    for (final rect in [
      const Rect.fromLTWH(195, 150, 315, 610),
      const Rect.fromLTWH(1030, 150, 335, 610),
    ]) {
      _adam.add(_crop(_sheets[0], rect));
    }
    for (final rect in [
      const Rect.fromLTWH(1480, 150, 390, 610),
      const Rect.fromLTWH(2300, 150, 370, 610),
    ]) {
      _clothedAdam.add(_crop(_sheets[0], rect));
    }
    for (final x in [95.0, 555.0, 990.0]) {
      _eve.add(_crop(_sheets[0], Rect.fromLTWH(x, 900, 365, 600)));
    }
    for (final x in [1420.0, 1870.0, 2310.0]) {
      _clothedEve.add(_crop(_sheets[0], Rect.fromLTWH(x, 900, 365, 600)));
    }
    for (final rect in [
      const Rect.fromLTWH(40, 260, 420, 320),
      const Rect.fromLTWH(470, 260, 425, 320),
      const Rect.fromLTWH(890, 260, 480, 320),
      const Rect.fromLTWH(1370, 260, 450, 320),
      const Rect.fromLTWH(1820, 260, 425, 320),
      const Rect.fromLTWH(2250, 260, 430, 320),
    ]) {
      _lions.add(_crop(_sheets[1], rect));
    }
  }

  @override
  void update(double dt) {
    if (!active) return;
    final step = math.max(0.0, dt);
    if (_scene < exileScene) _travel += step;
    if (_scene == exileScene && exile.started) {
      _travel += math.min(
        step,
        math.max(0, EdenExile.crossingDuration - exile.elapsed),
      );
    }
    exile.update(step);
    _sceneTime += step;
    storm.update(step);
  }

  void renderLandscape(Canvas canvas, CreationBackdrop field) {
    renderScenery(canvas, (canvas) => _renderLandscape(canvas, field));
  }

  void _renderLandscape(Canvas canvas, CreationBackdrop field) {
    final viewport = Offset.zero & size.toSize();
    if (_scene >= exileScene && _wasteland != null) {
      _wasteland!.render(
        canvas,
        size: size,
        overridePaint: Paint()..filterQuality = FilterQuality.none,
      );
      storm.size.setFrom(size);
      storm.renderClouds(canvas);
      exile.size.setFrom(size);
      return;
    }
    canvas.save();
    canvas.clipRect(viewport);
    storm.size.setFrom(size);
    storm.renderSky(canvas);
    // The daytime sun and pink sky are omitted. Cool, desaturate the terrain.
    canvas.saveLayer(
      viewport,
      Paint()
        ..colorFilter = const ColorFilter.matrix([
          0.14,
          0.12,
          0.08,
          0,
          0,
          0.16,
          0.18,
          0.12,
          0,
          2,
          0.19,
          0.24,
          0.20,
          0,
          8,
          0,
          0,
          0,
          1,
          0,
        ]),
    );
    for (final stage in [CreationStage.waters, CreationStage.land]) {
      final layer = field.layers[stage];
      if (layer == null) continue;
      final shift = _travel * (stage == CreationStage.land ? 0.075 : 0.012);
      for (var tile = shift.floor(); tile <= shift.floor() + 1; tile++) {
        canvas.save();
        canvas.translate((tile - shift) * size.x, 0);
        if (tile.isOdd) {
          canvas.translate(size.x, 0);
          canvas.scale(-1, 1);
        }
        canvas.scale((size.x + 1) / 320, size.y / 180);
        canvas.clipRect(const Rect.fromLTWH(0, 0, 320, 180));
        layer.renderTree(canvas);
        canvas.restore();
      }
    }
    canvas.restore();
    storm.renderClouds(canvas);
    for (var i = 0; i < 9; i++) {
      final x = ((i * 0.151 - _travel * 0.11) % 1.35 - 0.15) * size.x;
      final y = size.y * (0.94 + i % 3 * 0.015);
      final h = math.min(size.y * 0.06, size.x * 0.035);
      canvas.drawPath(
        Path()
          ..moveTo(x - h, y)
          ..lineTo(x - h * 0.3, y - h * 0.4)
          ..lineTo(x - h * 0.5, y - h)
          ..lineTo(x + h * 0.1, y - h * 0.5)
          ..lineTo(x + h * 0.5, y - h * 0.9)
          ..lineTo(x + h * 0.4, y)
          ..close(),
        Paint()
          ..isAntiAlias = false
          ..color = const Color(0xFF111D24),
      );
    }
    canvas.restore();
  }

  Paint get _actorPaint => Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.matrix([
      1.1,
      0,
      0,
      0,
      0,
      0,
      1.14,
      0,
      0,
      2,
      0,
      0,
      1.24,
      0,
      5,
      0,
      0,
      0,
      1,
      0,
    ]);
  @override
  void render(Canvas canvas) {
    if (!active || _sheets.isEmpty) return;
    final inPassage = _scene >= exileScene;
    final h = inPassage
        ? math.min(actionHeight * .34, size.x * .25)
        : math.min(actionHeight * .40, size.x * .32);
    final ground = actionHeight * (inPassage ? .82 : .91);
    if (lionVisible) {
      final lion = _lions[lionFrame];
      final height = h * 0.75;
      lion.render(
        canvas,
        position: Vector2(size.x * lionX, ground),
        size: Vector2(height * lion.srcSize.x / lion.srcSize.y, height),
        anchor: Anchor.bottomCenter,
        overridePaint: _actorPaint,
      );
    }
    final crossing = exile.crossing;
    final adamX = inPassage ? .18 + .50 * crossing : .52;
    final eveX = inPassage ? .28 + .56 * crossing : .74;
    _renderPerson(canvas, size.x * adamX, ground, h * 1.08, false);
    _renderPerson(canvas, size.x * eveX, ground, h, true);
    if (inPassage) {
      exile.size.setValues(size.x, actionHeight);
      exile.renderCaveShade(canvas);
      exile.renderBarrierAndGuardian(canvas);
    }
    storm.size.setFrom(size);
    canvas.save();
    if (inPassage) {
      canvas.clipRect(Rect.fromLTRB(exile.caveExitX, 0, size.x, size.y));
    }
    storm.renderRain(canvas);
    canvas.restore();
  }

  void _renderPerson(Canvas canvas, double x, double y, double h, bool eve) {
    if (_scene >= exileScene && !isRunning) {
      if (clothingProgress < 1) {
        canvas.saveLayer(
          Rect.fromLTWH(x - h, y - h * 1.1, h * 2, h * 1.2),
          Paint()..color = Color.fromRGBO(255, 255, 255, 1 - clothingProgress),
        );
        _renderStanding(canvas, x, y, h, eve);
        canvas.restore();
      }
      if (clothingProgress > 0) {
        final sprite = (eve ? _dressedEve : _dressedAdam)!;
        sprite.render(
          canvas,
          position: Vector2(x, y),
          size: Vector2(h * sprite.srcSize.x / sprite.srcSize.y, h),
          anchor: Anchor.bottomCenter,
          overridePaint: _actorPaint
            ..color = Color.fromRGBO(255, 255, 255, clothingProgress),
        );
      }
      return;
    }
    final frames = eve ? _eve : _adam;
    final dressed = eve ? _clothedEve : _clothedAdam;
    final frame = isRunning ? runningFrame % frames.length : 0;
    final bob = isRunning
        ? math.sin(_travel * 9 + (eve ? 0.6 : 0)).abs() * h * 0.015
        : 0.0;
    canvas.save();
    canvas.translate(x, y - bob);
    void draw(Sprite sprite, double alpha) {
      if (alpha <= 0) return;
      sprite.render(
        canvas,
        size: Vector2(h * sprite.srcSize.x / sprite.srcSize.y, h),
        anchor: Anchor(
          eve
              ? 0.53
              : frame == 0
              ? 0.42
              : 0.44,
          1,
        ),
        overridePaint: _actorPaint
          ..color = Color.fromRGBO(255, 255, 255, alpha),
      );
    }

    draw(frames[frame], 1 - clothingProgress);
    draw(dressed[frame], clothingProgress);
    canvas.restore();
  }

  void _renderStanding(Canvas canvas, double x, double y, double h, bool eve) {
    final sprite = (eve ? _sadEve : _sadAdam)!;
    final w = h * sprite.srcSize.x / sprite.srcSize.y;
    canvas.save();
    canvas.translate(x - w / 2, y - h);
    // Keep their feet planted; lower their heads after the guardian arrives.
    final split = sprite.srcSize.y * .25;
    final source = Rect.fromLTWH(
      sprite.srcPosition.x,
      sprite.srcPosition.y,
      sprite.srcSize.x,
      sprite.srcSize.y,
    );
    canvas.drawImageRect(
      sprite.image,
      Rect.fromLTRB(
        source.left,
        source.top + split,
        source.right,
        source.bottom,
      ),
      Rect.fromLTWH(0, h * .25, w, h * .75),
      _actorPaint,
    );
    canvas.save();
    if (isSad) {
      canvas.translate(w * .53, h * .25);
      canvas.rotate(.18);
      canvas.translate(-w * .53, -h * .25);
    }
    canvas.drawImageRect(
      sprite.image,
      Rect.fromLTWH(source.left, source.top, source.width, split),
      Rect.fromLTWH(0, 0, w, h * .25),
      _actorPaint,
    );
    canvas.restore();

    canvas.restore();
  }

  @override
  void onRemove() {
    exile.dispose();
    for (final sheet in _sheets) {
      sheet.image.dispose();
    }
    _sheets.clear();
    _adam.clear();
    _eve.clear();
    _clothedAdam.clear();
    _clothedEve.clear();
    _lions.clear();
    super.onRemove();
  }
}
