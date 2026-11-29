import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'art_keyer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Prepare the supplied clothed couple without changing the original',
    () async {
      final sprite = await loadKeyedArt(
        'prepared/sadadameve.png',
        minimumGray: 12,
        maximumGray: 115,
        tolerance: 12,
        edgeConnectedOnly: true,
        clearEnclosedPatches: false,
        cleanSpriteEdges: true,
        maximumWidth: 1376,
      );
      final data = (await sprite.image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!;
      await File('assets/images/prepared/sadadameve-solid.png').writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      sprite.image.dispose();
    },
  );
}
