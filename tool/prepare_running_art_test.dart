// flutter test tool/prepare_running_art_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'art_keyer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Prepare supplied Adam and Eve running sheets', () async {
    for (final name in ['adamrunning', 'everunning']) {
      final sprite = await loadKeyedArt(
        'prepared/$name.png',
        minimumGray: 20,
        maximumGray: 115,
        tolerance: 10,
        edgeConnectedOnly: true,
        cleanSpriteEdges: true,
        maximumWidth: 2752,
      );
      final data = (await sprite.image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!;
      await File('assets/images/prepared/$name-solid.png').writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      sprite.image.dispose();
    }
  });
}
