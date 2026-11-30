import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/village_scene.dart';
import 'package:itlective/sword_sound.dart';

import 'garden_story_test.dart' show capturePreview;

class _Sound extends SwordSound {
  int plays = 0, stops = 0, disposals = 0;
  double gain = 0;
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

  @override
  Future<void> setGain(double value) async {
    gain = value;
  }
}

void main() {
  testWidgets('Village animates, fits both verses, and owns its ambience', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(960, 540);
    addTearDown(tester.view.reset);
    for (final asset in VillageScene.audioLayers.keys) {
      expect(
        (await rootBundle.load('assets/$asset')).lengthInBytes,
        greaterThan(0),
      );
    }
    final sounds = List.generate(4, (_) => _Sound());
    var returns = 0;
    final scene = VillageScene(
      ambience: sounds,
      onReturnToNoah: () => returns++,
    );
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
    game.pauseEngine();
    expect(sounds.map((s) => s.plays), everyElement(1));
    expect(scene.backdrop.frameCount, greaterThan(1));
    final initial = scene.backdrop.frameNumber;
    game.update(.5);
    expect(scene.backdrop.frameNumber, isNot(initial));
    // Let the decoder run through a complete loop; no full-frame list is kept.
    await tester.runAsync(() async {
      for (var i = 0; i < scene.backdrop.frameCount + 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 15));
        game.update(.5);
      }
    });
    final bounds = <Size, Rect>{};
    for (var verse = 0; verse < 2; verse++) {
      if (scene.isTyping) scene.advance();
      expect(scene.dialogue.text, villageScript[verse]);
      for (final size in [const Size(960, 540), const Size(320, 568)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final rect =
            scene.dialoguePanel.position.toOffset() &
            scene.dialoguePanel.size.toSize();
        expect(rect, bounds.putIfAbsent(size, () => rect));
        expect(rect.bottom, closeTo(size.height - 12, .01));
        expect(scene.backdrop.size.toSize(), size);
        await capturePreview(
          tester,
          game,
          key,
          'village-$verse-${size.width.toInt()}',
        );
      }
      scene.advance();
    }
    expect(scene.textIndex, 1);
    expect(scene.isFinished, isFalse);
    expect(returns, 0);
    scene.advance(); // Repeated taps cannot skip or restart the exit fade.
    game.update(1.5);
    expect(scene.exitOpacity, closeTo(.5, .001));
    expect(sounds.map((s) => s.gain), everyElement(closeTo(.5, .001)));
    scene.pauseAudio();
    scene.pauseAudio();
    expect(sounds.map((s) => s.stops), everyElement(1));
    scene.resumeAudio();
    scene.resumeAudio();
    expect(sounds.map((s) => s.plays), everyElement(2));
    expect(sounds.map((s) => s.gain), everyElement(closeTo(.5, .001)));
    game.update(1.5);
    expect(scene.exitOpacity, 1);
    expect(returns, 1);
    game.update(1);
    scene.advance();
    expect(returns, 1);
    scene.disposeScene();
    scene.disposeScene();
    scene.resumeAudio();
    expect(sounds.map((s) => s.disposals), everyElement(1));
    expect(sounds.map((s) => s.plays), everyElement(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    expect(tester.takeException(), isNull);
  });
}
