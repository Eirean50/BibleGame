// flutter test tool/prepare_jesus_serpent_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'art_keyer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Prepare the supplied Jesus holding the serpent sheet', () async {
    // Keep the supplied sheet intact and export a transparent runtime copy.
    final sprite = await loadKeyedArt(
      'prepared/jesusserpent.png',
      minimumGray: 20,
      maximumGray: 115,
      tolerance: 10,
      edgeConnectedOnly: true,
      cleanSpriteEdges: true,
      maximumWidth: 2752,
    );
    final bytes = (await sprite.image.toByteData(
      format: ui.ImageByteFormat.png,
    ))!;
    await File('assets/images/prepared/jesusserpent-solid.png').writeAsBytes(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    sprite.image.dispose();
  });
}
