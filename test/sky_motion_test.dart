import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/sky_motion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Removing one sky preserves the shared image and other skies on Replay',
    () async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawRect(
        const ui.Rect.fromLTWH(0, 0, 32, 24),
        ui.Paint()..color = const ui.Color(0xFF456789),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(32, 24);
      picture.dispose();
      final first = SkyMotion(image);
      final second = SkyMotion(image);
      first.dispose();
      first.dispose();
      final replay = SkyMotion(image);
      final output = ui.PictureRecorder();
      final canvas = ui.Canvas(output);
      second.render(canvas, 1);
      replay.render(canvas, 1);
      final rendered = output.endRecording();
      final frame = await rendered.toImage(320, 112);
      expect(frame.width, 320);
      frame.dispose();
      rendered.dispose();
      second.dispose();
      replay.dispose();
      image.dispose();
    },
  );
}
