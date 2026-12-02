import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/ark_building.dart';

import 'garden_story_test.dart' show capturePreview;

void main() {
  testWidgets('Ark builds during its instructions without covering dialogue', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(960, 540);
    addTearDown(tester.view.reset);
    var continued = 0;
    var prepared = 0;
    var fade = 0.0;
    final scene = ArkBuilding(
      onContinue: () => continued++,
      onPrepareNext: () => prepared++,
      onDepartureFade: (value) => fade = value,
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
    game.update(2);
    final panels = <Size, Rect>{};
    for (var verse = 0; verse < 3; verse++) {
      expect(scene.textIndex, verse);
      expect(scene.backdrop.building, verse > 0);
      expect(scene.isNarrationVisible, isTrue);
      expect(scene.dialogue.text, arkInstructions[verse]);
      if (scene.isTyping) scene.advance();
      for (final size in [const Size(960, 540), const Size(320, 568)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final bounds =
            scene.dialoguePanel.position.toOffset() &
            scene.dialoguePanel.size.toSize();
        expect(bounds, panels.putIfAbsent(size, () => bounds));
        final painter = (scene.dialogue.textRenderer as TextPaint)
            .toTextPainter(scene.dialogue.text);
        painter.layout(maxWidth: scene.dialogue.width);
        expect(painter.height, lessThanOrEqualTo(scene.dialogue.height + 1));
        painter.dispose();
        await capturePreview(
          tester,
          game,
          key,
          'ark-instructions-$verse-${size.width.toInt()}',
        );
      }
      if (verse < 2) scene.advance();
    }
    expect(scene.backdrop.building, isTrue);
    expect(scene.isNarrationVisible, isTrue);
    expect(scene.backdrop.stageIndex, 0);
    for (var stage = 0; stage < 8; stage++) {
      expect(scene.backdrop.stageIndex, stage);
      for (final size in [const Size(960, 540), const Size(320, 568)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(scene.backdrop.stageIndex, stage);
        final ark = scene.backdrop.arkBounds;
        expect(ark.left, greaterThanOrEqualTo(0));
        expect(ark.right, lessThanOrEqualTo(size.width));
        expect(ark.top, greaterThanOrEqualTo(0));
        expect(ark.bottom, lessThan(scene.dialoguePanel.position.y));
        await capturePreview(
          tester,
          game,
          key,
          'ark-stage-$stage-${size.width.toInt()}',
        );
      }
      game.update(2.8);
      if (stage < 7) expect(scene.backdrop.stageBlend, greaterThan(0));
      game.update(.7);
    }
    expect(scene.backdrop.complete, isTrue);
    expect(continued, 0);
    // The player can finish reading even after construction is complete.
    expect(scene.isNarrationVisible, isTrue);
    final framedHeight = scene.backdrop.arkBounds.height;
    scene.advance();
    expect(scene.isNarrationVisible, isFalse);
    scene.advance();
    game.update(2);
    expect(continued, 0);
    expect(prepared, 1);
    expect(fade, 0);
    expect(scene.backdrop.arkBounds.height, greaterThanOrEqualTo(framedHeight));
    await capturePreview(tester, game, key, 'ark-complete-expanded');
    game.update(1.75);
    expect(fade, closeTo(.5, .02));
    game.update(100);
    expect(fade, 1);
    expect(prepared, 1);
    expect(continued, 1);
    game.update(10);
    expect(continued, 1);
    scene.backdrop.beginBuilding();
    expect(scene.backdrop.stageIndex, 7);
    expect(scene.backdrop.complete, isTrue);
    scene.backdrop.disposeArt();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });
}
