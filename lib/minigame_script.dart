import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A readable opening passage, with gameplay waiting for explicit continuation.
class MinigameScript {
  static const gatheringReference = 'Genesis 6:14–15';
  static const matchingReference = 'Genesis 6:19–20';
  static const gathering =
      'So make yourself an ark of cypress wood; make rooms in it and coat it '
      'with pitch inside and out.\n\n'
      'This is how you are to build it: The ark is to be three hundred cubits '
      'long, fifty cubits wide and thirty cubits high.';
  static const matching =
      'You are to bring into the ark two of all living creatures, male and '
      'female, to keep them alive with you.\n\n'
      'Two of every kind of bird, of every kind of animal and of every kind '
      'of creature that moves along the ground will come to you to be kept alive.';

  static Rect panel(Size size) => Rect.fromCenter(
    center: size.center(Offset.zero),
    width: math.min(780, size.width - 28),
    height: math.min(410, size.height - 28),
  );

  static Rect button(Size size) {
    final box = panel(size);
    return Rect.fromCenter(
      center: Offset(box.center.dx, box.bottom - 34),
      width: math.min(240, box.width - 32),
      height: 40,
    );
  }

  static void render(
    Canvas canvas,
    Size size,
    String passage, {
    required String reference,
  }) {
    const ink = Color(0xFF3C291A), cream = Color(0xFFF4D79E);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0x990D2223),
    );
    final box = panel(size);
    canvas.drawRect(box, Paint()..color = ink);
    canvas.drawRect(box.deflate(4), Paint()..color = cream);
    canvas.drawRect(
      box.deflate(8),
      Paint()
        ..color = const Color(0xFFAA7743)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final area = Rect.fromLTRB(
      box.left + 20,
      box.top + 20,
      box.right - 20,
      button(size).top - 44,
    );
    late TextPainter text;
    for (double font = 25; font >= 10; font--) {
      text = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: passage,
          style: TextStyle(
            fontFamily: 'PixelifySans',
            fontSize: font,
            height: 1.25,
            color: ink,
          ),
        ),
      );
      text.layout(maxWidth: area.width);
      if (text.height <= area.height || font == 10) break;
      text.dispose();
    }
    text.paint(
      canvas,
      Offset(
        area.left,
        area.top + math.max(0, (area.height - text.height) / 2),
      ),
    );
    text.dispose();
    text = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: reference,
        style: const TextStyle(
          fontFamily: 'PixelifySans',
          fontSize: 17,
          color: ink,
        ),
      ),
    );
    text.layout(maxWidth: area.width);
    text.paint(
      canvas,
      Offset(box.center.dx - text.width / 2, button(size).top - 30),
    );
    final next = button(size);
    canvas.drawRect(next, Paint()..color = ink);
    text.text = const TextSpan(
      text: 'CONTINUE',
      style: TextStyle(fontFamily: 'PixelifySans', fontSize: 18, color: cream),
    );
    text.layout(maxWidth: next.width);
    text.paint(canvas, next.center - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }
}
