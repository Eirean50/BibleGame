import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'keyed_art.dart';
import 'noah_transition_timing.dart';

const noahFavorText = 'But Noah found favor in the sight of the LORD.';
const noahFamilyText =
    'This is the account of Noah and his family.\n\n'
    'Noah was a righteous man, blameless among the people of his time, '
    'and he walked faithfully with God. '
    'Noah had three sons: Shem, Ham and Japheth.';

class NoahArrival extends PositionComponent {
  double elapsed = -1;
  Sprite? _house;
  Sprite? _noah;
  Sprite? _family;
  bool get active => elapsed >= 0;
  double get verseOpacity =>
      ((elapsed - NoahTransitionTiming.verseStart) / 2).clamp(0.0, 1.0);
  double get houseOpacity =>
      ((elapsed - NoahTransitionTiming.houseStart) /
              NoahTransitionTiming.houseFade)
          .clamp(0.0, 1.0);
  double get familyTextOpacity =>
      ((elapsed - NoahTransitionTiming.familyTextStart) / 2).clamp(0.0, 1.0);
  double get familyOpacity =>
      ((elapsed - NoahTransitionTiming.familyStart) /
              NoahTransitionTiming.familyFade)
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
    _family = await loadKeyedArt('shehampeth-clean.png');
  }

  @override
  void update(double dt) {
    if (active) elapsed += math.max(0, dt);
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    final viewport = Offset.zero & size.toSize();
    final familyText = _passage(noahFamilyText, family: true);
    final familyTextTop = size.y - familyText.height - 48;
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
      // Reframe the yard above the longer passage so the family stands on
      // visible ground instead of overlapping the text or floating over a roof.
      final familyStage = Rect.fromLTWH(0, 0, size.x, familyTextTop - 12);
      if (familyTextOpacity > 0) {
        final familyFit = applyBoxFit(
          BoxFit.cover,
          _house!.srcSize.toSize(),
          familyStage.size,
        );
        canvas.saveLayer(
          familyStage,
          Paint()..color = Color.fromRGBO(255, 255, 255, familyTextOpacity),
        );
        canvas.drawImageRect(
          _house!.image,
          Alignment.bottomCenter.inscribe(familyFit.source, _house!.src),
          familyStage,
          Paint()..filterQuality = FilterQuality.none,
        );
        canvas.restore();
      }
      final height = math.min(size.y * .31, size.x * .32);
      _noah!.render(
        canvas,
        position: Vector2(size.x * .48, size.y * .79),
        size: Vector2(height * _noah!.srcSize.x / _noah!.srcSize.y, height),
        anchor: Anchor.bottomCenter,
        overridePaint: Paint()
          ..filterQuality = FilterQuality.none
          ..color = Color.fromRGBO(255, 255, 255, 1 - familyTextOpacity),
      );
      if (familyOpacity > 0 && _family != null) {
        final ratio = _family!.srcSize.x / _family!.srcSize.y;
        final height = math.min(
          math.min(familyStage.height * .75, (size.x - 24) / ratio),
          math.max(1.0, familyTextTop - 30),
        );
        _family!.render(
          canvas,
          position: Vector2(size.x * .5, familyStage.height * .94),
          size: Vector2(height * ratio, height),
          anchor: Anchor.bottomCenter,
          overridePaint: Paint()
            ..filterQuality = FilterQuality.none
            ..color = Color.fromRGBO(255, 255, 255, familyOpacity),
        );
      }
      canvas.restore();
    }
    if (familyTextOpacity > 0) {
      _drawPassage(canvas, familyText, familyTextTop, familyTextOpacity);
    }
    familyText.dispose();
    if (verseOpacity <= 0 || familyTextOpacity >= 1) return;
    final text = _passage(noahFavorText);
    _drawPassage(
      canvas,
      text,
      size.y - text.height - 34,
      verseOpacity * (1 - familyTextOpacity),
    );
    text.dispose();
  }

  TextPainter _passage(String value, {bool family = false}) {
    final text = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    for (double font = size.x < 500 ? 22 : 30; font >= 12; font--) {
      text.text = TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'PixelifySans',
          fontSize: font,
          height: 1.2,
          color: const Color(0xFFFFF1D2),
        ),
      );
      text.layout(maxWidth: math.max(1, math.min(900, size.x - 40)));
      if (!family || text.height <= size.y * .38) break;
    }
    return text;
  }

  void _drawPassage(
    Canvas canvas,
    TextPainter text,
    double top,
    double opacity,
  ) {
    canvas.saveLayer(
      Offset.zero & size.toSize(),
      Paint()..color = Color.fromRGBO(255, 255, 255, opacity),
    );
    // Keep the line in the same position as the house appears behind it.
    canvas.drawRect(
      Rect.fromLTWH(0, top - 16, size.x, text.height + 50),
      Paint()..color = Color.fromRGBO(8, 15, 12, houseOpacity * .78),
    );
    text.paint(canvas, Offset((size.x - text.width) / 2, top));
    canvas.restore();
  }

  @override
  void onRemove() {
    _house?.image.dispose();
    _noah?.image.dispose();
    _family?.image.dispose();
    super.onRemove();
  }
}
