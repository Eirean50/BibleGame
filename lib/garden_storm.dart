import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

/// Deterministic storm clock shared by the flashes and delayed thunder cues.
class GardenStorm {
  final size = Vector2.zero();
  double elapsed = 0;
  static const firstLightning = 3.2;
  static const interval = 7.8;
  static const thunderDelay = 0.35;
  int get thunderCount => elapsed < firstLightning + thunderDelay
      ? 0
      : ((elapsed - firstLightning - thunderDelay) / interval).floor() + 1;
  double get flash => elapsed < firstLightning
      ? 0
      : (1 - ((elapsed - firstLightning) % interval) / 0.55).clamp(0.0, 1.0);
  void update(double dt) => elapsed += math.max(0.0, dt);

  void renderSky(Canvas canvas) {
    canvas.drawRect(
      Offset.zero & size.toSize(),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.y),
          const [Color(0xFF080D1B), Color(0xFF27354B), Color(0xFF101F28)],
          const [0, 0.6, 1],
        ),
    );
  }

  void renderClouds(Canvas canvas) {
    for (var layer = 0; layer < 3; layer++) {
      final cloud = Path()
        ..moveTo(0, 0)
        ..lineTo(size.x, 0);
      for (var i = 32; i >= 0; i--) {
        final y =
            size.y *
            (0.08 +
                layer * 0.06 +
                0.025 * math.sin(i * 0.65 + elapsed * 0.12 + layer));
        cloud.lineTo((i + 1) / 33 * size.x, y);
        cloud.lineTo(i / 33 * size.x, y);
      }
      canvas.drawPath(cloud..close(), Paint()..color = const Color(0x77070C18));
    }
    canvas.drawRect(
      Offset.zero & size.toSize(),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, size.y * 0.3),
          Offset(0, size.y),
          const [Color(0x002F4359), Color(0x302F4359), Color(0x002F4359)],
          [0, 0.4, 1],
        ),
    );
    if (flash <= 0) return;
    final strike = ((elapsed - firstLightning) / interval).floor();
    final x = size.x * (strike.isEven ? 0.66 : 0.35);
    final bolt = Path()
      ..moveTo(x, 0)
      ..lineTo(x - 25, size.y * 0.13)
      ..lineTo(x - 7, size.y * 0.12)
      ..lineTo(x - 41, size.y * 0.31)
      ..lineTo(x - 27, size.y * 0.19);
    for (final width in [8.0, 2.0]) {
      canvas.drawPath(
        bolt,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = Color.fromRGBO(
            204,
            225,
            255,
            flash * (width == 8 ? 0.25 : 0.9),
          ),
      );
    }
  }

  void renderRain(Canvas canvas) {
    canvas.save();
    canvas.clipRect(Offset.zero & size.toSize());
    for (final foreground in [false, true]) {
      final count = (size.x / (foreground ? 8 : 13)).round().clamp(25, 180);
      final paint = Paint()
        ..strokeWidth = foreground ? 1.3 : 0.8
        ..color = foreground
            ? const Color(0x6699B6CE)
            : const Color(0x334F718D);
      for (var i = 0; i < count; i++) {
        final y =
            ((i * 0.618 + elapsed * (foreground ? 1.25 : 0.8)) % 1) *
                (size.y + 30) -
            15;
        final x = ((i * 0.7549 - elapsed * 0.11) % 1) * (size.x + 60) - 30;
        final length = foreground ? 13.0 : 8.0;
        canvas.drawLine(
          Offset(x, y),
          Offset(x - length * 0.45, y + length),
          paint,
        );
        if (foreground && i % 4 == 0) {
          final ripple = (elapsed * 2 + i * 0.17) % 1;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(x, size.y * (0.92 + i % 3 * 0.025)),
              width: 3 + ripple * 10,
              height: 1 + ripple * 2,
            ),
            Paint()
              ..style = PaintingStyle.stroke
              ..color = Color.fromRGBO(136, 172, 193, (1 - ripple) * 0.25),
          );
        }
      }
    }
    if (flash > 0) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(191, 216, 255, flash * 0.24),
      );
    }
    canvas.restore();
  }
}
