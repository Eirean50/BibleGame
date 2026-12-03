import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'keyed_art.dart';
import 'noah_transition_timing.dart';
import 'story_dialogue_panel.dart';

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
  final _familyPanel = StoryDialoguePanel();
  Rect get familyDialogueBounds {
    final width = math.min(1160.0, size.x - 24);
    final height = math.min(
      size.y - 56,
      size.x < 500
          ? (size.y * .40).clamp(200.0, 260.0)
          : (size.y * .28).clamp(size.y < 400 ? 144.0 : 180.0, 220.0),
    );
    return Rect.fromLTWH(
      (size.x - width) / 2,
      size.y - height - 44,
      width,
      height,
    );
  }

  Rect get familyTextArea {
    final box = familyDialogueBounds;
    return Rect.fromLTRB(
      box.left + 24,
      box.top + 36,
      box.right - 24,
      box.bottom - 36,
    );
  }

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
      final source = const Alignment(
        -.4,
        0,
      ).inscribe(fitted.source, _house!.src);
      final familyFeet = math.min(size.y * .79, familyDialogueBounds.top - 12);
      final zoom = ((size.y - familyFeet) / (size.y * .21)).clamp(1.0, 3.5);
      final familySource = Rect.fromLTWH(
        source.center.dx - source.width / zoom / 2,
        source.bottom - source.height / zoom,
        source.width / zoom,
        source.height / zoom,
      );
      final cameraT =
          familyTextOpacity * familyTextOpacity * (3 - 2 * familyTextOpacity);
      canvas.drawImageRect(
        _house!.image,
        Rect.lerp(source, familySource, cameraT)!,
        viewport,
        Paint()..filterQuality = FilterQuality.none,
      );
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
        final feet = math.min(size.y * .79, familyDialogueBounds.top - 12);
        final height = math.min(
          math.min(size.y * .43, (size.x - 32) / ratio),
          math.max(1.0, feet - 12),
        );
        _family!.render(
          canvas,
          position: Vector2(size.x * .5, feet),
          size: Vector2(height * ratio, height),
          anchor: Anchor.bottomCenter,
          overridePaint: Paint()
            ..filterQuality = FilterQuality.none
            ..color = Color.fromRGBO(255, 255, 255, familyOpacity),
        );
      }
      canvas.restore();
    }
    if (familyTextOpacity > .5) {
      _drawFamilyDialogue(canvas, (familyTextOpacity - .5) * 2);
    }
    if (verseOpacity <= 0 || familyTextOpacity >= .5) return;
    final text = _passage(noahFavorText);
    _drawPassage(
      canvas,
      text,
      size.y - text.height - 34,
      verseOpacity * (1 - familyTextOpacity * 2),
    );
    text.dispose();
  }

  void _drawFamilyDialogue(Canvas canvas, double opacity) {
    final box = familyDialogueBounds, area = familyTextArea;
    canvas.saveLayer(
      Offset.zero & size.toSize(),
      Paint()..color = Color.fromRGBO(255, 255, 255, opacity),
    );
    _familyPanel.size.setValues(box.width, box.height);
    canvas.save();
    canvas.translate(box.left, box.top);
    _familyPanel.render(canvas);
    canvas.restore();
    late TextPainter body;
    for (double font = size.x < 500 ? 22 : 28; font >= 10; font--) {
      body = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: noahFamilyText,
          style: TextStyle(
            fontFamily: 'PixelifySans',
            fontSize: font,
            height: 1.12,
            color: const Color(0xFF302015),
          ),
        ),
      )..layout(maxWidth: area.width);
      if (body.height <= area.height || font == 10) break;
      body.dispose();
    }
    body.paint(canvas, area.topLeft);
    body.dispose();
    void label(String value, double top, double font) {
      final text = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: value,
          style: TextStyle(
            fontFamily: 'PixelifySans',
            fontSize: font,
            color: const Color(0xFF6B4025),
          ),
        ),
      )..layout(maxWidth: area.width);
      text.paint(canvas, Offset(area.left, top));
      text.dispose();
    }

    label('NOAH AND HIS FAMILY', box.top + 14, 12);
    label('Genesis 6:9–10', box.bottom - 27, 14);
    canvas.restore();
  }

  TextPainter _passage(String value) {
    final text = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    text.text = TextSpan(
      text: value,
      style: TextStyle(
        fontFamily: 'PixelifySans',
        fontSize: size.x < 500 ? 22 : 30,
        height: 1.2,
        color: const Color(0xFFFFF1D2),
      ),
    );
    text.layout(maxWidth: math.max(1, math.min(900, size.x - 40)));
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
