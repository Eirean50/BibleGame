import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flutter/painting.dart';

import 'keyed_art.dart';

/// The couple clears the passage before the cave barrier rises and the guardian arrives.
class EdenExile {
  EdenExile({bool completed = false}) : elapsed = completed ? duration : -1;

  static const crossingDuration = 3.2;
  static const riseEnd = 5.4;
  static const angelStart = 5.6;
  static const angelEnd = 8.2;
  static const duration = 9.2;
  double elapsed;
  final size = Vector2.zero();
  final _angels = <Sprite>[];
  Sprite? _cave;
  bool get started => elapsed >= 0;
  bool get coupleCleared => elapsed >= crossingDuration;
  bool get entranceSealed => elapsed >= riseEnd;
  bool get angelArrived => elapsed >= angelEnd;
  bool get complete => elapsed >= duration;
  double get crossing => (elapsed / crossingDuration).clamp(0.0, 1.0);

  double get barrierRise =>
      ((elapsed - crossingDuration) / (riseEnd - crossingDuration)).clamp(
        0.0,
        1.0,
      );
  bool get angelVisible => elapsed >= angelStart;

  // Match the cave mouth painted into wasteland.png at every viewport size.
  Rect get barrierBounds =>
      Rect.fromLTWH(size.x * .04, size.y * .22, size.x * .34, size.y * .62);

  double get caveExitX => size.x * .42;

  void begin() {
    if (!started) elapsed = 0;
  }

  void update(double dt) {
    if (started) elapsed += math.max(0, dt);
  }

  Future<void> load() async {
    _cave = await loadKeyedArt('cave-solid.png');
    final image = (await Flame.images.load('AngelsSpriteSheetNew.png')).clone();
    for (var i = 0; i < 4; i++) {
      _angels.add(
        Sprite(
          image,
          srcPosition: Vector2(i * image.width / 8, 0),
          srcSize: Vector2(image.width / 8, image.height.toDouble()),
        ),
      );
    }
  }

  void dispose() {
    _cave?.image.dispose();
    _cave = null;
    if (_angels.isNotEmpty) _angels.first.image.dispose();
    _angels.clear();
  }

  void renderCaveShade(Canvas canvas) {
    // Shade the people while inside, fading as they cross the cave mouth.
    canvas.drawRect(
      Rect.fromLTRB(0, 0, caveExitX, size.y),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(barrierBounds.left, 0),
          Offset(caveExitX, 0),
          const [Color(0x9904090E), Color(0x6604090E), Color(0x0004090E)],
          const [0, .65, 1],
        ),
    );
  }

  void renderBarrierAndGuardian(Canvas canvas) {
    if (!coupleCleared) return;
    final bounds = barrierBounds;
    if (barrierRise > 0 && _cave != null) {
      final rise = barrierRise * barrierRise * (3 - 2 * barrierRise);
      final destination = bounds.shift(Offset(0, bounds.height * (1 - rise)));
      canvas.save();
      // The stone emerges from below the ground, never from the sky.
      canvas.clipRect(Rect.fromLTRB(0, 0, size.x, size.y * .84));
      canvas.drawImageRect(
        _cave!.image,
        const Rect.fromLTWH(60, 100, 625, 540),
        destination,
        Paint()
          ..filterQuality = FilterQuality.none
          ..colorFilter = const ColorFilter.mode(
            Color(0xFFB1BDC9),
            BlendMode.modulate,
          ),
      );
      canvas.restore();
    }
    final dust = math.sin(barrierRise * math.pi).clamp(0.0, 1.0);
    for (var i = 0; i < 10; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            bounds.left + bounds.width * (i + .5) / 10,
            size.y * .82 - math.sin(i + elapsed) * bounds.height * .02,
          ),
          width: bounds.width * .17,
          height: bounds.height * .10,
        ),
        Paint()..color = Color.fromRGBO(145, 154, 166, dust * .3),
      );
    }
    if (elapsed < angelStart || _angels.isEmpty) return;
    final descent = ((elapsed - angelStart) / (angelEnd - angelStart)).clamp(
      0.0,
      1.0,
    );
    final ease = 1 - math.pow(1 - descent, 3);
    final h = math.min(size.y * .29, size.x * .23);
    final x = size.x * .28;
    final y = -h + (size.y * .39 + h) * ease + math.sin(elapsed * 2) * 2;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: h * 1.3, height: h * 1.5),
      Paint()..color = const Color(0x22FFF2B6),
    );
    _angels[(elapsed * 7).floor() % 4].render(
      canvas,
      position: Vector2(x, y),
      size: Vector2.all(h),
      anchor: Anchor.center,
      overridePaint: Paint()..filterQuality = FilterQuality.none,
    );
    // A turning, flaming sword guards the sealed way to the tree of life.
    canvas.save();
    canvas.translate(x + h * .62, y + h * .2);
    canvas.rotate(math.sin(elapsed * 1.5) * .7);
    canvas.drawRect(
      Rect.fromLTWH(-h * .06, -h * .42, h * .12, h * .52),
      Paint()..color = const Color(0xFFFF943A),
    );
    for (var i = 0; i < 6; i++) {
      final fy = -h * .44 + i * h * .08;
      canvas.drawPath(
        Path()
          ..moveTo(-h * .06, fy + h * .1)
          ..lineTo(h * (.12 + .04 * math.sin(elapsed * 11 + i)), fy - h * .08)
          ..lineTo(h * .05, fy + h * .12)
          ..close(),
        Paint()..color = const Color(0xFFFFCD57),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(-h * .02, -h * .4, h * .04, h * .53),
      Paint()..color = const Color(0xFFFFF1C3),
    );
    canvas.drawRect(
      Rect.fromLTWH(-h * .12, h * .08, h * .24, h * .035),
      Paint()..color = const Color(0xFFC79F55),
    );
    canvas.restore();
  }
}
