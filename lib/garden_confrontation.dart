import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'forbidden_fruit_actors.dart';
import 'keyed_art.dart';

/// Genesis 3:8–14. Movement is staged around the foreground tree.
class GardenConfrontation extends PositionComponent {
  GardenConfrontation({required this.characterPaint, bool completed = false})
    : _scene = completed ? 34 : -1,
      _elapsed = completed ? 5 : 0,
      _eveAccusing = completed,
      _pointingElapsed = completed ? 2 : 0;

  final Paint characterPaint;
  int _scene;
  double _elapsed;
  double _burnElapsed = -1;
  double _returnElapsed = 0;
  double _pointingElapsed;
  bool _called = false;
  bool _eveAccusing;
  final _sheets = <Sprite>[];
  final _adamWalk = <Sprite>[];
  final _eveWalk = <Sprite>[];
  final _jesusWalk = <Sprite>[];
  final _jesusShock = <Sprite>[];
  Sprite? _jesusCalling;
  Sprite? _jesusAngry;
  Sprite? _jesusHoldingSerpent;
  final _fear = <Sprite>[];
  final _pointing = <Sprite>[];
  static const hideDuration = 1.3;
  static const entranceDuration = 3.2;
  static const returnDuration = 1.8;

  bool get active => _scene >= 18;
  bool get judgmentActive => _scene == 24 || _scene == 25;
  static const burnDuration = 1.6;
  static const blastDuration = 1.0;
  bool get serpentBurning => _scene == 25 && _burnElapsed >= 0 && !serpentGone;
  bool get serpentGone =>
      _scene >= 26 || (_scene == 25 && _burnElapsed >= burnDuration);
  double get burnElapsed => _burnElapsed;
  double get blastProgress =>
      ((_burnElapsed - burnDuration) / blastDuration).clamp(0.0, 1.0);
  bool get flightStarted => serpentGone;
  void igniteSerpent() {
    if (_scene == 25 && _burnElapsed < 0) _burnElapsed = 0;
  }

  static const serpentLiftStart = 0.65;
  static const serpentLiftDuration = 1.8;
  static const judgmentDuration = 3.0;
  double get judgmentElapsed => _scene == 25
      ? _elapsed + 5
      : judgmentActive
      ? _elapsed
      : 0;
  double get serpentTransfer => _scene >= 25
      ? 1
      : judgmentActive
      ? _smooth((_elapsed - serpentLiftStart) / serpentLiftDuration)
      : 0;
  bool get serpentInHand =>
      judgmentActive && serpentTransfer >= 1 && !serpentGone;
  Offset get serpentHand => Offset(
    size.x * 0.23 + _eveHeight * 1.15 * 0.202,
    size.y * 0.91 - _eveHeight * 1.15 * 0.69,
  );
  double get heldSerpentHeight => _eveHeight * 0.50;
  bool get footstepsStarted =>
      active && (_scene > 18 || _elapsed >= hideDuration);
  bool get jesusWalking =>
      _scene == 18 &&
      _elapsed >= hideDuration &&
      _elapsed < hideDuration + entranceDuration;
  bool get coupleReturning =>
      _scene == 19 && _called && _returnElapsed < returnDuration;
  bool get coupleHidden =>
      (_scene == 18 && _elapsed >= hideDuration) || (_scene == 19 && !_called);
  bool get adamPointing => _scene == 22;
  bool get evePointing => _scene == 23 && _eveAccusing;
  bool get jesusShocked => _scene == 23;
  bool get canLeaveScene => switch (_scene) {
    18 => _elapsed >= 5,
    19 => _called && _returnElapsed >= returnDuration,
    22 => _elapsed >= 1.2,
    23 => _eveAccusing && _pointingElapsed >= 1.2,
    24 => _elapsed >= judgmentDuration,
    25 => _burnElapsed >= burnDuration + blastDuration,
    _ => _elapsed >= 0.8,
  };

  void showScene(int scene) {
    if (scene == _scene) return;
    _scene = scene;
    _elapsed = 0;
    _returnElapsed = 0;
    _called = false;
    _eveAccusing = false;
    _pointingElapsed = 0;
  }

  void answerCall() {
    if (_scene == 19) _called = true;
  }

  void accuseSerpent() {
    if (_scene == 23) _eveAccusing = true;
  }

  Sprite _crop(
    Sprite sheet,
    Rect crop, {
    double width = 2752,
    double height = 1536,
  }) => Sprite(
    sheet.image,
    srcPosition: Vector2(
      crop.left / width * sheet.image.width,
      crop.top / height * sheet.image.height,
    ),
    srcSize: Vector2(
      crop.width / width * sheet.image.width,
      crop.height / height * sheet.image.height,
    ),
  );

  @override
  Future<void> onLoad() async {
    for (final name in [
      'adamwalking-solid.png',
      'evewalk-solid.png',
      'jesuswalking-solid.png',
      'jesusshocked-solid.png',
      'evetalking-solid.png',
      'adampoint-solid.png',
      'jesusangry-solid.png',
      'evepoint-solid.png',
      'jesusserpent-solid.png',
    ]) {
      _sheets.add(await loadKeyedArt(name));
    }
    // User-selected standing, speaking and pointing pose: top row, fifth.
    _jesusCalling = _crop(_sheets[6], const Rect.fromLTWH(1930, 145, 330, 620));
    // Raised hand and shouting face from the supplied angry sprite sheet.
    _jesusAngry = _crop(_sheets[6], const Rect.fromLTWH(600, 900, 370, 600));
    // Bottom row, second pose: God angrily addresses the serpent in His hand.
    _jesusHoldingSerpent = _crop(
      _sheets[8],
      const Rect.fromLTWH(620, 900, 310, 600),
    );
    for (final crop in ForbiddenFruitActors.walkCrops) {
      _adamWalk.add(_crop(_sheets[0], crop));
    }
    for (final x in [90.0, 560.0, 990.0, 1430.0, 1880.0, 2308.0]) {
      _eveWalk.add(_crop(_sheets[1], Rect.fromLTWH(x, 140, 380, 630)));
    }
    for (final x in [135.0, 570.0, 1010.0, 1430.0, 1855.0, 2285.0]) {
      _jesusWalk.add(_crop(_sheets[2], Rect.fromLTWH(x, 145, 370, 620)));
    }
    for (final crop in [
      const Rect.fromLTWH(160, 145, 270, 620),
      const Rect.fromLTWH(1460, 145, 340, 620),
      const Rect.fromLTWH(1910, 145, 335, 620),
    ]) {
      _jesusShock.add(_crop(_sheets[3], crop));
    }
    _fear.addAll([
      _crop(_sheets[0], const Rect.fromLTWH(1900, 910, 310, 585)),
      _crop(_sheets[4], const Rect.fromLTWH(165, 920, 290, 580)),
      _crop(_sheets[4], const Rect.fromLTWH(615, 920, 245, 580)),
      _crop(_sheets[5], const Rect.fromLTWH(620, 160, 225, 600)),
      _crop(_sheets[7], const Rect.fromLTWH(600, 155, 270, 610)),
    ]);
    _pointing.addAll([
      _crop(_sheets[5], const Rect.fromLTWH(1940, 165, 315, 600)),
      _crop(_sheets[7], const Rect.fromLTWH(1070, 155, 340, 610)),
    ]);
  }

  @override
  void update(double dt) {
    if (!active) return;
    final step = math.max(0.0, dt);
    _elapsed += step;
    if (_scene == 25 && _burnElapsed >= 0) _burnElapsed += step;
    if (_called) _returnElapsed += step;
    if (_eveAccusing) _pointingElapsed += step;
  }

  double _smooth(double t) {
    final p = t.clamp(0.0, 1.0);
    return p * p * (3 - 2 * p);
  }

  double get _eveHeight => math.min(size.y * 0.34, size.x * 0.27);
  void _draw(
    Canvas canvas,
    Sprite sprite,
    double x,
    double height, {
    bool flip = false,
    double pelvis = 0.5,
  }) {
    canvas.save();
    canvas.translate(size.x * x, size.y * 0.91);
    if (flip) canvas.scale(-1, 1);
    sprite.render(
      canvas,
      anchor: Anchor(pelvis, 1),
      size: Vector2(height * sprite.srcSize.x / sprite.srcSize.y, height),
      overridePaint: characterPaint,
    );
    canvas.restore();
  }

  /// The trunk and foliage paint over the moving couple.
  void renderBehindTree(Canvas canvas) {
    if (!active || _sheets.isEmpty || coupleHidden) return;
    if (_scene != 18 && !coupleReturning) return;
    final hiding = _scene == 18;
    final t = _smooth(
      hiding ? _elapsed / hideDuration : _returnElapsed / returnDuration,
    );
    final adamX = hiding
        ? 0.378 + (0.73 - 0.378) * t
        : 0.73 + (0.40 - 0.73) * t;
    final eveX = hiding ? 0.512 + (0.73 - 0.512) * t : 0.73 + (0.53 - 0.73) * t;
    final frame = ((_elapsed * (hiding ? 12 : 8)).floor() % 5) + 1;
    _draw(canvas, _adamWalk[frame], adamX, _eveHeight * 1.1, flip: !hiding);
    _draw(canvas, _eveWalk[frame], eveX, _eveHeight, flip: !hiding);
  }

  @override
  void render(Canvas canvas) {
    if (!active || _sheets.isEmpty) return;
    if (footstepsStarted) {
      final progress = _scene == 18
          ? _smooth((_elapsed - hideDuration) / entranceDuration)
          : 1.0;
      final frame = jesusWalking ? ((_elapsed * 7).floor() % 5) + 1 : 0;
      final jesus = serpentInHand
          ? _jesusHoldingSerpent!
          : judgmentActive
          ? _jesusAngry!
          : jesusShocked
          ? _jesusShock[_eveAccusing ? 2 : 1]
          : _scene == 19
          ? _jesusCalling!
          : _scene == 21
          ? _jesusShock[0]
          : _jesusWalk[frame];
      _draw(
        canvas,
        jesus,
        -0.08 + 0.31 * progress,
        _eveHeight * 1.15,
        pelvis: serpentInHand ? 0.40 : 0.5,
      );
    }
    if (_scene == 18 || coupleHidden || coupleReturning) return;
    if (adamPointing) {
      _draw(canvas, _pointing[0], 0.40, _eveHeight * 1.1, pelvis: 0.38);
    } else {
      _draw(
        canvas,
        _fear[evePointing ? 3 : 0],
        0.40,
        _eveHeight * 1.1,
        flip: true,
      );
    }
    if (evePointing) {
      _draw(canvas, _pointing[1], 0.53, _eveHeight, pelvis: 0.30);
    } else {
      _draw(canvas, _fear[adamPointing ? 4 : 2], 0.53, _eveHeight, flip: true);
    }
    if (serpentBurning) _renderSerpentFire(canvas);
  }

  void _renderSerpentFire(Canvas canvas) {
    final h = _eveHeight * 1.15;
    final center = serpentHand + Offset(0, h * 0.20);
    for (var i = 0; i < 13; i++) {
      final phase = (_burnElapsed * 1.5 + i * 0.17) % 1;
      final x = center.dx + math.sin(i * 4.7) * h * 0.13;
      final y = center.dy + h * 0.25 - phase * h * 0.8;
      final width = h * (0.06 + 0.05 * (1 - phase));
      final fire = Path()
        ..moveTo(x - width, y)
        ..lineTo(x - width * 0.7, y - h * 0.10)
        ..lineTo(x + math.sin(i + _burnElapsed * 12) * width, y - h * 0.27)
        ..lineTo(x + width, y - h * 0.05)
        ..lineTo(x + width * 0.6, y)
        ..close();
      canvas.drawPath(
        fire,
        Paint()
          ..isAntiAlias = false
          ..color = Color.fromRGBO(
            255,
            i.isEven ? 92 : 183,
            25,
            (1 - phase) * 0.9,
          ),
      );
    }
  }

  void renderBlast(Canvas canvas) {
    if (_scene != 25 || !serpentGone || blastProgress >= 1) return;
    final t = blastProgress;
    final center = serpentHand;
    final radius = _eveHeight * (0.2 + t * 2.0);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _eveHeight * 0.15 * (1 - t)
        ..color = Color.fromRGBO(255, 192, 73, 1 - t),
    );
    for (var i = 0; i < 24; i++) {
      final angle = i * math.pi * 2 / 24;
      final p = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawRect(
        Rect.fromCenter(center: p, width: 5 * (1 - t), height: 8 * (1 - t)),
        Paint()..color = Color.fromRGBO(255, 130 + i % 3 * 40, 45, 1 - t),
      );
    }
    canvas.drawRect(
      Offset.zero & size.toSize(),
      Paint()..color = Color.fromRGBO(255, 224, 180, 0.45 * (1 - t)),
    );
  }

  @override
  void onRemove() {
    for (final sheet in _sheets) {
      sheet.image.dispose();
    }
    _sheets.clear();
    _adamWalk.clear();
    _eveWalk.clear();
    _jesusWalk.clear();
    _jesusShock.clear();
    _jesusCalling = null;
    _jesusAngry = null;
    _jesusHoldingSerpent = null;
    _fear.clear();
    _pointing.clear();
    super.onRemove();
  }
}
