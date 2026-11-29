import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'art_keyer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Prepare the cave barrier while preserving its enclosed highlights',
    () async {
      final sprite = await loadKeyedArt(
        'prepared/cave.png',
        minimumGray: 240,
        tolerance: 12,
        edgeConnectedOnly: true,
        cleanSpriteEdges: true,
        clearEnclosedPatches: false,
      );
      final data = (await sprite.image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!;
      await File('assets/images/prepared/cave-solid.png').writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      sprite.image.dispose();
    },
  );
}
