import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'art_keyer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Prepare supplied storm chase sprites without changing the originals',
    () async {
      for (final name in ['lionrun', 'adameverun']) {
        final sprite = await loadKeyedArt(
          'prepared/$name.png',
          minimumGray: 12,
          maximumGray: 115,
          tolerance: name == 'lionrun' ? 22 : 10,
          edgeConnectedOnly: true,
          cleanSpriteEdges: true,
          maximumWidth: 1376,
        );
        final data = (await sprite.image.toByteData(
          format: ui.ImageByteFormat.png,
        ))!;
        await File('assets/images/prepared/$name-solid.png').writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        sprite.image.dispose();
      }
    },
  );
}
