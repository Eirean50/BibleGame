import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/noah_calling.dart';
import 'package:itlective/sword_sound.dart';

import 'garden_story_test.dart' show capturePreview;

class _Choir extends SwordSound {
  int plays = 0, stops = 0, disposals = 0;
  @override
  Future<void> play() async {
    plays++;
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<void> dispose() async {
    disposals++;
  }
}

void main() {
  testWidgets('Noah looks up once, receives light, then Genesis 6:13 appears', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(960, 540);
    addTearDown(tester.view.reset);
    expect(
      (await rootBundle.load('assets/${NoahCalling.choirAsset}')).lengthInBytes,
      greaterThan(0),
    );
    final choir = _Choir();
    final scene = NoahCalling(choir: choir);
    final game = FlameGame(children: [scene]);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: GameWidget(game: game),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (var i = 0; i < 300 && !scene.isMounted; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    expect(scene.isMounted, isTrue);
    expect(choir.plays, 1); // Starts as the kneeling scene appears.
    game.pauseEngine();
    expect(scene.backdrop.poseIndex, 0);
    expect(scene.isNarrationVisible, isFalse);
    scene.advance();
    expect(scene.dialogue.currentChar, 0);
    game.update(2.4);
    expect(choir.plays, 1);
    game.update(.1);
    expect(choir.plays, 1);
    await capturePreview(tester, game, key, 'noah-calling-bowed');
    game.update(2.75);
    expect(scene.backdrop.poseIndex, 2);
    expect(scene.backdrop.lightStrength, greaterThan(.8));
    expect(scene.isNarrationVisible, isFalse);
    await capturePreview(tester, game, key, 'noah-calling-looking');
    game.update(2.25);
    expect(scene.backdrop.poseIndex, 5);
    expect(scene.isNarrationVisible, isTrue);
    expect(scene.backdrop.lightStrength, 1);
    game.update(.1);
    scene.advance();
    expect(scene.dialogue.text, noahCallingVerse);
    for (final size in [
      const Size(960, 540),
      const Size(320, 568),
      const Size(568, 320),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(scene.backdrop.noahFeet.dy, lessThan(scene.dialoguePanel.y));
      expect(scene.backdrop.poseIndex, 5);
      expect(scene.dialogue.y + scene.dialogue.height, lessThan(size.height));
      await capturePreview(
        tester,
        game,
        key,
        'noah-calling-${size.width.toInt()}',
      );
    }
    game.update(30);
    expect(scene.backdrop.poseIndex, 5);
    expect(choir.plays, 1);
    scene.pauseAudio();
    scene.pauseAudio();
    expect(choir.stops, 1);
    scene.resumeAudio();
    scene.resumeAudio();
    game.update(1);
    expect(choir.plays, 2);
    scene.disposeScene();
    scene.disposeScene();
    expect(choir.disposals, 1);
    scene.resumeAudio();
    expect(choir.plays, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });
}
