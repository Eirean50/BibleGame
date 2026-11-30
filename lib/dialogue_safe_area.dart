import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

/// Keep foreground action above the dialogue while scenery fills the screen.
mixin DialogueSafeArea on PositionComponent {
  double dialogueInset = 0;
  double get actionHeight => math.max(1, size.y - dialogueInset);

  /// Reframe the landscape around the action, then continue its ground behind
  /// the floating dialogue. Feet stay on the terrain without a black footer.
  void renderScenery(Canvas canvas, void Function(Canvas) paint) {
    if (dialogueInset <= 0 || size.y <= 0) {
      paint(canvas);
      return;
    }
    canvas.save();
    canvas.scale(1, actionHeight / size.y);
    paint(canvas);
    canvas.restore();
    final groundStrip = size.y * .04;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, actionHeight, size.x, size.y));
    canvas.translate(0, actionHeight);
    canvas.scale(1, (size.y - actionHeight) / groundStrip);
    canvas.translate(0, -(size.y - groundStrip));
    paint(canvas);
    canvas.restore();
  }
}
