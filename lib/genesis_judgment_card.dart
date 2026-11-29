import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

const genesisJudgmentText =
    'The LORD saw that the wickedness of humankind was great in the earth, '
    'and that every inclination of the thoughts of their hearts was only evil continually.\n\n'
    'And the LORD was sorry that he had made humankind on the earth, '
    'and it grieved him to his heart.\n\n'
    'So the LORD said, "I will blot out from the earth the human beings I have created - '
    'people together with animals and creeping things and birds of the air, '
    'for I am sorry that I have made them."';
const genesisJudgmentReference = 'Genesis 6:5-7';

/// A quiet, full-screen scripture card, with its reference below the passage.
class GenesisJudgmentCard {
  static const sectionFadeDuration = 2.5;
  static const sectionPause = .5;
  static const revealDuration = sectionFadeDuration * 4 + sectionPause * 3;
  final size = Vector2.zero();
  final _paragraphs = <TextPainter>[];
  final _paragraphBounds = <Rect>[];
  TextPainter? _reference;
  Size? _laidOutSize;
  Rect textBounds = Rect.zero;
  Rect referenceBounds = Rect.zero;

  void layout() {
    if (size.x <= 0 || size.y <= 0 || _laidOutSize == size.toSize()) return;
    _laidOutSize = size.toSize();
    for (final paragraph in _paragraphs) {
      paragraph.dispose();
    }
    _paragraphs.clear();
    _paragraphBounds.clear();
    _reference?.dispose();
    final margin = size.x < 500 ? 24.0 : 48.0;
    final width = math.min(900.0, size.x - margin * 2);
    final availableHeight = math.max(1.0, size.y - 112);
    var fontSize = size.x < 500 ? 18.0 : 25.0;
    TextPainter measure(String text, double font) => TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Georgia',
          fontSize: font,
          height: 1.45,
          color: const Color(0xFFF2EEE6),
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
    final texts = genesisJudgmentText.split('\n\n');
    void measureParagraphs() {
      for (final paragraph in _paragraphs) {
        paragraph.dispose();
      }
      _paragraphs
        ..clear()
        ..addAll(texts.map((text) => measure(text, fontSize)));
    }

    double passageHeight() =>
        _paragraphs.fold<double>(
          0,
          (height, paragraph) => height + paragraph.height,
        ) +
        fontSize * 1.45 * 2;
    measureParagraphs();
    while (passageHeight() > availableHeight && fontSize > 10) {
      fontSize--;
      measureParagraphs();
    }
    final height = passageHeight();
    textBounds = Rect.fromLTWH(
      (size.x - width) / 2,
      24 + (availableHeight - height) / 2,
      width,
      height,
    );
    var top = textBounds.top;
    for (final paragraph in _paragraphs) {
      _paragraphBounds.add(
        Rect.fromLTWH(
          (size.x - paragraph.width) / 2,
          top,
          paragraph.width,
          paragraph.height,
        ),
      );
      top += paragraph.height + fontSize * 1.45;
    }
    _reference = TextPainter(
      text: const TextSpan(
        text: genesisJudgmentReference,
        style: TextStyle(
          fontFamily: 'Georgia',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          color: Color(0xFFE8C681),
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
    referenceBounds = Rect.fromLTWH(
      (size.x - _reference!.width) / 2,
      textBounds.bottom + 20,
      _reference!.width,
      _reference!.height,
    );
  }

  /// Each paragraph finishes fading before the next one begins; citation last.
  double sectionOpacity(int index, double progress) {
    final elapsed = progress.clamp(0.0, 1.0) * revealDuration;
    final fraction =
        ((elapsed - index * (sectionFadeDuration + sectionPause)) /
                sectionFadeDuration)
            .clamp(0.0, 1.0);
    return fraction * fraction * (3 - 2 * fraction);
  }

  void render(Canvas canvas, double progress) {
    if (progress <= 0) return;
    layout();
    if (_paragraphs.isEmpty) return;
    for (var index = 0; index < 4; index++) {
      final opacity = sectionOpacity(index, progress);
      if (opacity <= 0) continue;
      canvas.saveLayer(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(255, 255, 255, opacity),
      );
      if (index < 3) {
        _paragraphs[index].paint(canvas, _paragraphBounds[index].topLeft);
      } else {
        _reference!.paint(canvas, referenceBounds.topLeft);
      }
      canvas.restore();
    }
  }

  void dispose() {
    for (final paragraph in _paragraphs) {
      paragraph.dispose();
    }
    _paragraphs.clear();
    _paragraphBounds.clear();
    _reference?.dispose();
    _reference = null;
  }
}
