import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'keyed_art.dart';
import 'noah_transition_timing.dart';

const noahFavorText = 'But Noah found favor in the sight of the LORD.';

class NoahArrival extends PositionComponent {
  double elapsed = -1;
  Sprite? _house;
  Sprite? _noah;
  bool get active => elapsed >= 0;
  double get verseOpacity =>
      ((elapsed - NoahTransitionTiming.verseStart) / 2).clamp(0.0, 1.0);
  double get houseOpacity =>
      ((elapsed - NoahTransitionTiming.houseStart) /
              NoahTransitionTiming.houseFade)
          .clamp(0.0, 1.0);
  void begin() {
    if (!active) elapsed = 0;
  }

  @override
  Future<void> onLoad() async {
    _house = await loadKeyedArt('noahhouse.png');
    // This single-pose cutout already has alpha. Gray color-keying would also
    // erase shadows in Noah's robe and hair.
    _noah = await loadKeyedArt('noahstatic-clean.png');
  }

  @override
  void update(double dt) {
    if (active) elapsed += math.max(0, dt);
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    final viewport = Offset.zero & size.toSize();
    if (houseOpacity > 0 && _house != null) {
      canvas.saveLayer(
        viewport,
        Paint()..color = Color.fromRGBO(255, 255, 255, houseOpacity),
      );
      final fitted = applyBoxFit(
        BoxFit.cover,
        _house!.srcSize.toSize(),
        size.toSize(),
      );
      canvas.drawImageRect(
        _house!.image,
        const Alignment(-.4, 0).inscribe(fitted.source, _house!.src),
        viewport,
        Paint()..filterQuality = FilterQuality.none,
      );
      final height = math.min(size.y * .31, size.x * .32);
      _noah!.render(
        canvas,
        position: Vector2(size.x * .48, size.y * .79),
        size: Vector2(height * _noah!.srcSize.x / _noah!.srcSize.y, height),
        anchor: Anchor.bottomCenter,
        overridePaint: Paint()..filterQuality = FilterQuality.none,
      );
      canvas.restore();
    }
    if (verseOpacity <= 0) return;
    final text = TextPainter(
      text: TextSpan(
        text: noahFavorText,
        style: TextStyle(
          fontFamily: 'PixelifySans',
          fontSize: size.x < 500 ? 22 : 30,
          height: 1.2,
          color: const Color(0xFFFFF1D2),
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: math.max(1, math.min(900, size.x - 48)));
    final top = size.y - text.height - 34;
    canvas.saveLayer(
      viewport,
      Paint()..color = Color.fromRGBO(255, 255, 255, verseOpacity),
    );
    // Keep the line in the same position as the house appears behind it.
    canvas.drawRect(
      Rect.fromLTWH(0, top - 16, size.x, text.height + 50),
      Paint()..color = Color.fromRGBO(8, 15, 12, houseOpacity * .78),
    );
    text.paint(canvas, Offset((size.x - text.width) / 2, top));
    canvas.restore();
    text.dispose();
  }

  @override
  void onRemove() {
    _house?.image.dispose();
    _noah?.image.dispose();
    super.onRemove();
  }
}
