import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

/// A parchment dialogue window with a stepped wooden pixel border.
class StoryDialoguePanel extends PositionComponent {
  StoryDialoguePanel() : super(priority: 10);

  @override
  void render(Canvas canvas) {
    final rect = Offset.zero & size.toSize();
    final paint = Paint()..isAntiAlias = false;
    void fill(Rect bounds, int color) {
      canvas.drawRect(bounds, paint..color = Color(color));
    }

    fill(rect.translate(4, 5), 0x660F0905);
    fill(rect, 0xFF442817);
    fill(rect.deflate(3), 0xFFB5783D);
    fill(rect.deflate(6), 0xFF6B4025);
    fill(rect.deflate(9), 0xFFF3D59E);
    fill(Rect.fromLTWH(9, 9, size.x - 18, 3), 0xFFFFE9BD);
    fill(Rect.fromLTWH(9, size.y - 12, size.x - 18, 3), 0xFFD8AD70);
    for (final x in [4.0, size.x - 8]) {
      for (final y in [4.0, size.y - 8]) {
        fill(Rect.fromLTWH(x, y, 4, 4), 0xFFF2CC88);
      }
    }
  }
}
