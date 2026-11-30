import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/creation_backdrop.dart';
import 'package:itlective/garden_story.dart';
import 'package:itlective/garden_flight.dart';
import 'package:itlective/genesis_audio.dart';
import 'package:itlective/sword_sound.dart';

class _CueSound extends SwordSound {
  int plays = 0;
  @override
  Future<void> play() async => plays++;
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

Future<void> capturePreview(
  WidgetTester tester,
  FlameGame game,
  GlobalKey key,
  String name,
) async {
  if (!const bool.fromEnvironment('GENESIS_PREVIEW')) return;
  game.resumeEngine();
  await tester.pump(const Duration(milliseconds: 1));
  game.pauseEngine();
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    await Directory('build').create(recursive: true);
    await File('build/$name.png').writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    image.dispose();
  });
}

void main() {
  test('Cave crossing starts on scene entry without waiting for dialogue', () {
    final flight = GardenFlight();
    flight.showScene(GardenFlight.exileScene);
    expect(flight.exile.started, isTrue);
    expect(flight.isRunning, isTrue);
    flight.update(.5);
    expect(flight.exile.crossing, greaterThan(0));
    expect(flight.travelTime, .5);
    flight.showScene(GardenFlight.exileScene);
    expect(flight.exile.elapsed, .5);
  });
  testWidgets('Screen taps continue from Genesis 3:1 through 3:21', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(960, 540);
    addTearDown(tester.view.reset);
    var finishes = 0;
    final story = GardenStory(onFinished: () => finishes++);
    final game = FlameGame(children: [story]);
    await tester.pumpWidget(MaterialApp(home: GameWidget(game: game)));
    await tester.runAsync(() async {
      for (var i = 0; i < 500 && !story.isMounted; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    expect(story.isMounted, isTrue);
    game.pauseEngine();
    for (var line = 0; line < 11; line++) {
      expect(story.textIndex, line);
      if (story.isTyping) story.advance();
      game.update(20);
      game.update(20);
      story.advance();
    }
    game.update(15);
    expect(story.dialogue.text, startsWith('[3:1]'));
    expect(story.canAdvance, isTrue);
    for (var line = 11; line < gardenStoryScript.length; line++) {
      expect(story.textIndex, line);
      final verse = line < 31 ? line - 10 : [22, 23, 24, 21][line - 31];
      expect(story.dialogue.text, startsWith('[3:$verse]'));
      if (line == 13) {
        expect(
          story.isTyping,
          isFalse,
        ); // Read the whole warning during the hold.
        game.update(GardenStoryBackdrop.transitionDuration);
        expect(story.backdrop.treeOpacity, 1);
        game.update(4.99);
        await tester.tapAt(const Offset(480, 470));
        expect(story.textIndex, 13); // Taps cannot shorten the five seconds.
        game.update(0.01);
        expect(
          story.textIndex,
          14,
        ); // Return automatically without another tap.
        expect(story.backdrop.encounter.isWalking, isFalse);
        continue;
      }
      // Exercise the actual pointer dispatcher, both on the scene and panel.
      if (story.isTyping) await tester.tapAt(const Offset(480, 470));
      game.update(
        0,
      ); // Start taking the fruit after the serpent finishes speaking.
      game.update(
        line == 16 || line == 33
            ? 12
            : line == 18
            ? 5
            : 3,
      );
      await tester.tapAt(
        line.isEven ? const Offset(480, 470) : const Offset(100, 100),
      );
      await tester.pump();
    }
    game.update(GardenStory.endingFadeDuration);
    expect(finishes, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Rapid screen taps cannot skip the forbidden tree fade', (
    tester,
  ) async {
    final story = GardenStory(onFinished: () {});
    final game = FlameGame(children: [story]);
    await tester.pumpWidget(MaterialApp(home: GameWidget(game: game)));
    await tester.runAsync(() async {
      for (var i = 0; i < 500 && !story.isMounted; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    expect(story.isMounted, isTrue);
    game.pauseEngine();
    await tester.tapAt(const Offset(100, 100)); // Reveal the first line.
    await tester.tapAt(const Offset(100, 100)); // Enter the tree scene.
    expect(story.textIndex, 1);
    for (var i = 0; i < 5; i++) {
      await tester.tapAt(const Offset(100, 100));
    }
    expect(story.textIndex, 1);
    expect(story.backdrop.currentScene, 1);
    // Exercise the real frame loop, not a direct call to game.update().
    game.resumeEngine();
    for (var i = 0; i < 190; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    game.pauseEngine();
    expect(story.backdrop.isTransitioning, isFalse);
    expect(story.backdrop.treeOpacity, 1);
    expect(story.textIndex, 1);
    await tester.tapAt(const Offset(100, 100));
    expect(story.textIndex, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Garden continues through sleep, rib light, Eve rising and reunion',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(960, 540);
      addTearDown(tester.view.reset);
      if (const bool.fromEnvironment('GENESIS_PREVIEW')) {
        await tester.runAsync(() async {
          final font = File('C:/Windows/Fonts/consola.ttf');
          if (await font.exists()) {
            await (FontLoader(
              'monospace',
            )..addFont(font.readAsBytes().then(ByteData.sublistView))).load();
          }
        });
      }
      var finishes = 0;
      var serpentCues = 0;
      var awakeningCues = 0;
      var judgmentCues = 0;
      var chaseCues = 0;
      final panelBoundsByViewport = <Size, Rect>{};
      final cue = _CueSound();
      final footsteps = _CueSound();
      final thunder = _CueSound();
      final explosion = _CueSound();
      final story = GardenStory(
        onSerpentScene: () => serpentCues++,
        onAwakening: () => awakeningCues++,
        onJudgment: () => judgmentCues++,
        onChase: () => chaseCues++,
        onFinished: () => finishes++,
        audio: GenesisAudio(
          reveal: cue,
          footsteps: footsteps,
          thunder: thunder,
          explosion: explosion,
        ),
      );
      final game = FlameGame(children: [story]);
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
        for (var i = 0; i < 500 && !story.isMounted; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
      });
      expect(story.isMounted, isTrue);
      game.pauseEngine();
      final naming = story.backdrop.naming;
      expect(naming.layers.containsKey(CreationStage.animals), isFalse);
      expect(naming.layers.containsKey(CreationStage.people), isFalse);
      expect(naming.layers[CreationStage.seaLife]!.birds, hasLength(2));
      expect(naming.layers[CreationStage.angels]!.angels, hasLength(3));
      expect(naming.layers[CreationStage.seaLife]!.showFish, isFalse);
      expect(naming.layers.values.every((layer) => layer.opacity == 1), isTrue);
      game.update(10);
      expect(naming.adam.currentFrame, 0); // No invisible animation time.

      for (var line = 0; line < gardenStoryScript.length; line++) {
        expect(story.textIndex, line);
        expect(story.backdrop.currentScene, line);
        expect(story.dialogue.text, gardenStoryScript[line]);
        if (line >= 12) {
          game.update(0);
          expect(story.isNarrationVisible, isTrue);
          expect(story.backdrop.encounter.hasArrived, isTrue);
          expect(story.backdrop.encounter.isWalking, isFalse);
          expect(story.backdrop.encounter.eveProgress, closeTo(0.5, 0.001));
          expect(story.backdrop.encounter.forbiddenOpacity, 0);
          expect(story.backdrop.encounter.isSpeaking, line == 14 || line == 15);
          expect(serpentCues, 1); // No replay of the entrance or soundtrack.
          if (line == 12) expect(story.backdrop.isTransitioning, isFalse);
        }
        if (line == 23) {
          expect(story.backdrop.encounter.confrontation.jesusShocked, isTrue);
          expect(story.backdrop.encounter.confrontation.evePointing, isFalse);
          game.update(0.5);
          expect(story.backdrop.encounter.confrontation.evePointing, isFalse);
        }
        if (line == 25) {
          expect(
            story.backdrop.encounter.confrontation.serpentBurning,
            isFalse,
          );
          expect(story.backdrop.encounter.confrontation.serpentGone, isFalse);
        }
        if (story.isTyping) story.advance();
        if (const [1, 2, 3, 5, 8, 10, 13, 14].contains(line)) {
          expect(story.backdrop.isTransitioning, isTrue);
          if (line == 2) {
            story.advance();
            expect(finishes, 0); // A rapid tap cannot cut off the last fade.
          }
          game.update(1);
          expect(story.backdrop.isTransitioning, isTrue);
          game.update(1);
          expect(story.backdrop.isTransitioning, isFalse);
          if (line == 1 || line == 10 || line == 13) {
            story.advance();
            expect(
              story.textIndex,
              line,
            ); // Hold the fully visible tree briefly.
            game.update(GardenStoryBackdrop.treeHoldDuration);
            expect(story.backdrop.treeOpacity, 1);
            if (line == 13) {
              expect(story.backdrop.tree.shineIntensity, greaterThan(0));
              expect(cue.plays, 2); // Rib chime, then the fruit's chime once.
              await capturePreview(tester, game, key, 'genesis-fruit-shine');
            }
          }
        }
        if (line == 2) {
          game.update(4);
          expect(naming.adam.currentFrame, inInclusiveRange(3, 10));
        }
        final adam = story.backdrop.sleeping.figures;
        if (line == 3) {
          expect(cue.plays, 0);
          expect(adam.isAsleep, isFalse);
          story.advance();
          expect(story.textIndex, 3);
          game.update(2.6);
          expect(adam.isAsleep, isTrue);
          expect(cue.plays, 1);
          game.update(1.6);
          expect(adam.shineIntensity, closeTo(1, 0.01));
          await capturePreview(tester, game, key, 'genesis-rib-glow');
          game.update(1.6);
          expect(adam.shineFinished, isTrue);
        }
        if (line == 4) {
          expect(adam.isEveVisible, isTrue);
          expect(adam.eveFinished, isFalse);
          story.advance();
          expect(story.textIndex, 4);
          game.update(2);
          await capturePreview(tester, game, key, 'genesis-eve-rising');
          game.update(3.6);
          expect(adam.eveFinished, isTrue);
          expect(cue.plays, 1);
        }
        if (line == 5) {
          game.update(5);
          expect(story.backdrop.couple.currentFrame, 11);
        }
        if (line == 8) {
          expect(story.backdrop.garden.includeEve, isFalse);
          expect(story.backdrop.commandGarden.includeEve, isTrue);
          expect(story.backdrop.commandGarden.isGroupVisible, isTrue);
          story.advance();
          expect(story.textIndex, 8); // Show the full group's animation first.
          game.update(3);
          expect(story.backdrop.commandGarden.currentFrame, 5);
        }
        if (line == 9) {
          expect(story.backdrop.isTransitioning, isFalse);
          expect(story.backdrop.commandGarden.currentFrame, 5);
        }
        if (line == 11) {
          final encounter = story.backdrop.encounter;
          expect(
            encounter.field.layers.containsKey(CreationStage.angels),
            isFalse,
          );
          expect(serpentCues, 0);
          expect(story.isNarrationVisible, isFalse);
          expect(encounter.elapsed, 0);
          expect(
            encounter.field.layers.containsKey(CreationStage.people),
            isFalse,
          );
          for (var tap = 0; tap < 5; tap++) {
            story.advance();
          }
          expect(story.dialogue.currentChar, 0);
          game.update(4);
          expect(encounter.forbiddenOpacity, 0);
          expect(encounter.eveProgress, closeTo(0.28, 0.001));
          game.update(1);
          expect(encounter.forbiddenOpacity, 1);
          expect(encounter.forbiddenSnakeVisible, isFalse);
          game.update(1.19);
          expect(encounter.forbiddenSnakeVisible, isFalse);
          expect(serpentCues, 0);
          game.update(0.02);
          expect(encounter.forbiddenSnakeVisible, isTrue);
          expect(serpentCues, 1);
          await capturePreview(tester, game, key, 'genesis-forbidden-snake');
          game.update(3.78);
          expect(encounter.forbiddenOpacity, 1);
          expect(encounter.treeVisible, isFalse);
          game.update(0.01);
          expect(serpentCues, 1);
          expect(encounter.forbiddenOpacity, 1);
          game.update(11 - encounter.elapsed);
          expect(encounter.forbiddenOpacity, 0);
          expect(encounter.forbiddenSnakeVisible, isFalse);
          expect(encounter.treeVisible, isTrue);
          expect(encounter.isWalking, isTrue);
          game.update(2);
          expect(encounter.eveProgress, closeTo(0.39, 0.001));
          expect(story.isNarrationVisible, isFalse);
          expect(story.dialogue.currentChar, 0);
          await capturePreview(tester, game, key, 'genesis-eve-approach');
          game.update(2);
          expect(encounter.hasArrived, isTrue);
          expect(encounter.isWalking, isFalse);
          expect(encounter.eveFrame, 0);
          expect(encounter.eveProgress, closeTo(0.5, 0.001));
          expect(serpentCues, 1);
          expect(story.isNarrationVisible, isTrue);
          expect(story.dialogue.currentChar, 0);
          game.update(0.14);
          expect(story.dialogue.currentChar, greaterThan(0));
          expect(encounter.isSpeaking, isTrue);
          story.advance();
          game.update(1);
          expect(encounter.isSpeaking, isFalse);
          expect(encounter.eveProgress, closeTo(0.5, 0.001));
        }
        final fruit = story.backdrop.encounter.fruitActors;
        if (line == 15) {
          expect(fruit.hasFruit, isFalse);
          game.update(0);
          expect(fruit.hasFruit, isTrue);
          story.advance();
          expect(story.textIndex, 15);
          game.update(1.2);
          expect(fruit.holdingFinished, isTrue);
          expect(cue.plays, 2);
        }
        if (line == 16) {
          tester.view.physicalSize = const Size(960, 540);
          await tester.pumpAndSettle();
          expect(fruit.adamIsWalking, isTrue);
          expect(fruit.bothHaveEaten, isFalse);
          expect(awakeningCues, 0);
          game.update(0.25);
          expect(fruit.adamWalkFrame, 2);
          await capturePreview(tester, game, key, 'genesis-adam-walking');
          for (var stage = 0; stage < 5; stage++) {
            expect(fruit.eatingStage, stage);
            story.advance();
            expect(story.textIndex, 16); // Do not skip the bite or handoff.
            await capturePreview(tester, game, key, 'genesis-eating-$stage');
            expect(awakeningCues, 0);
            game.update(stage == 0 ? 1.75 : 2);
          }
          expect(fruit.adamIsWalking, isFalse);
          expect(fruit.bothHaveEaten, isTrue);
          expect(awakeningCues, 1);
          expect(fruit.eatingFinished, isFalse);
          story.advance();
          expect(story.textIndex, 16);
          game.update(0.2);
          await capturePreview(tester, game, key, 'genesis-awakening-recoil');
          game.update(1.8);
          expect(fruit.eatingFinished, isTrue);
        }
        if (line == 17) {
          story.advance();
          expect(finishes, 0);
          game.update(3);
          expect(fruit.awarenessFinished, isTrue);
          expect(awakeningCues, 1);
        }
        final confrontation = story.backdrop.encounter.confrontation;
        if (line == 18) {
          tester.view.physicalSize = const Size(960, 540);
          await tester.pumpAndSettle();
          expect(confrontation.active, isTrue);
          expect(confrontation.coupleHidden, isFalse);
          expect(footsteps.plays, 0);
          game.update(0.65);
          await capturePreview(tester, game, key, 'genesis-running-to-hide');
          story.advance();
          expect(story.textIndex, 18);
          game.update(0.65);
          expect(confrontation.coupleHidden, isTrue);
          expect(confrontation.jesusWalking, isTrue);
          expect(footsteps.plays, 1);
          game.update(1.6);
          await capturePreview(tester, game, key, 'genesis-jesus-walking');
          game.update(2.1);
          expect(confrontation.jesusWalking, isFalse);
          expect(story.canAdvance, isTrue);
          expect(footsteps.plays, 1);
        }
        if (line == 19) {
          expect(confrontation.coupleHidden, isTrue);
          story.advance();
          expect(story.textIndex, 19);
          game.update(0); // Complete the call before they come out.
          expect(confrontation.coupleReturning, isTrue);
          game.update(0.9);
          await capturePreview(tester, game, key, 'genesis-coming-out');
          story.advance();
          expect(story.textIndex, 19);
          game.update(0.9);
          expect(confrontation.coupleReturning, isFalse);
          expect(confrontation.coupleHidden, isFalse);
          expect(story.canAdvance, isTrue);
        }
        if (line == 20 || line == 21) game.update(1);
        if (line == 22) {
          expect(confrontation.adamPointing, isTrue);
          expect(confrontation.evePointing, isFalse);
          story.advance();
          expect(story.textIndex, 22);
          game.update(1.2);
        }
        if (line == 23) {
          game.update(0);
          expect(confrontation.adamPointing, isFalse);
          expect(confrontation.evePointing, isTrue);
          story.advance();
          expect(finishes, 0);
          game.update(1.2);
          expect(story.canFinish, isTrue);
          expect(footsteps.plays, 1);
        }
        if (line == 24) {
          tester.view.physicalSize = const Size(960, 540);
          await tester.pumpAndSettle();
          await capturePreview(tester, game, key, 'genesis-judgment-lightning');
          expect(judgmentCues, 1);
          expect(thunder.plays, 1);
          expect(confrontation.judgmentActive, isTrue);
          expect(confrontation.jesusShocked, isFalse);
          expect(confrontation.serpentInHand, isFalse);
          story.advance();
          expect(finishes, 0);
          game.update(1.55);
          expect(confrontation.serpentTransfer, closeTo(0.5, 0.001));
          await capturePreview(tester, game, key, 'genesis-serpent-summoned');
          story.advance();
          expect(story.textIndex, 24);
          game.update(1.45);
          expect(confrontation.serpentInHand, isTrue);
          expect(story.canFinish, isTrue);
          expect(judgmentCues, 1);
          expect(thunder.plays, 1);
        }
        if (line == 25) {
          tester.view.physicalSize = const Size(960, 540);
          await tester.pumpAndSettle();
          expect(confrontation.serpentInHand, isTrue);
          expect(confrontation.serpentGone, isFalse);
          game.update(0); // The final word starts the fire.
          expect(confrontation.serpentBurning, isTrue);
          story.advance();
          expect(story.textIndex, 25);
          game.update(0.8);
          await capturePreview(tester, game, key, 'genesis-serpent-fire');
          expect(explosion.plays, 0);
          game.update(0.8);
          expect(confrontation.serpentGone, isTrue);
          expect(confrontation.serpentInHand, isFalse);
          expect(explosion.plays, 1);
          expect(thunder.plays, 2);
          expect(story.backdrop.encounter.flight.active, isTrue);
          expect(chaseCues, 1);
          await capturePreview(tester, game, key, 'genesis-serpent-explosion');
          story.advance();
          expect(story.textIndex, 25);
          game.update(1.0);
          expect(story.textIndex, 26);
          continue;
        }
        if (line >= 26) {
          final flight = story.backdrop.encounter.flight;
          final before = flight.travelTime;
          if (line < 33) {
            expect(flight.isRunning, isTrue);
            if (line < 32) expect(flight.lionVisible, isTrue);
            game.update(2);
            expect(flight.travelTime, greaterThan(before));
            expect(flight.fullyClothed, isFalse);
          } else if (line == 33) {
            tester.view.physicalSize = const Size(960, 540);
            await tester.pumpAndSettle();
            game.update(0);
            expect(flight.exile.started, isTrue);
            expect(flight.exile.coupleCleared, isFalse);
            story.advance();
            expect(story.textIndex, 33);
            game.update(0.5);
            await capturePreview(tester, game, key, 'genesis-dark-cave');
            game.update(2.7);
            expect(flight.exile.coupleCleared, isTrue);
            expect(flight.exile.entranceSealed, isFalse);
            game.update(1);
            expect(flight.exile.barrierRise, inExclusiveRange(0, 1));
            expect(flight.exile.angelVisible, isFalse);
            await capturePreview(tester, game, key, 'genesis-cave-rising');
            game.update(1.2);
            expect(flight.exile.entranceSealed, isTrue);
            expect(flight.exile.barrierRise, 1);
            expect(flight.exile.angelArrived, isFalse);
            game.update(1.5);
            await capturePreview(tester, game, key, 'genesis-angel-descending');
            story.advance();
            expect(story.textIndex, 33);
            game.update(2.4);
            expect(flight.exile.angelArrived, isTrue);
            expect(flight.isSad, isTrue);
            expect(flight.fullyClothed, isFalse);
            expect(story.canAdvance, isTrue);
          } else {
            game.update(0.8);
            expect(flight.isRunning, isFalse);
            story.advance();
            expect(finishes, 0);
            game.update(0.8);
            await capturePreview(tester, game, key, 'genesis-clothing-change');
            game.update(1.4);
            expect(flight.fullyClothed, isTrue);
            expect(flight.lionVisible, isFalse);
            expect(flight.exile.entranceSealed, isTrue);
            expect(flight.isSad, isTrue);
          }
          expect(explosion.plays, 1);
          expect(thunder.plays, 2 + flight.storm.thunderCount);
          expect(chaseCues, 1);
        }
        for (final size in [
          if (line == 10) const Size(1917, 947),
          const Size(960, 540),
          const Size(320, 568),
          const Size(568, 320),
        ]) {
          tester.view.physicalSize = size;
          await tester.pumpAndSettle();
          expect(
            story.dialogue.y + story.dialogue.height,
            lessThanOrEqualTo(size.height - 40),
          );
          expect(story.backdrop.currentScene, line);
          expect(story.backdrop.size.toSize(), size);
          final panelBounds =
              story.dialoguePanel.position.toOffset() &
              story.dialoguePanel.size.toSize();
          expect(
            panelBounds,
            panelBoundsByViewport.putIfAbsent(size, () => panelBounds),
          );
          final text = TextPainter(
            text: TextSpan(
              text: story.dialogue.text,
              style: (story.dialogue.textRenderer as TextPaint).style,
            ),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: story.dialogue.width);
          expect(text.height, lessThanOrEqualTo(story.dialogue.height + 1));
          text.dispose();
          expect(
            story.dialoguePanel.y + story.dialoguePanel.height,
            closeTo(size.height - 12, .01),
          );
          expect(story.backdrop.actionHeight, lessThan(story.dialoguePanel.y));
          expect(story.dialogue.y, greaterThan(story.dialoguePanel.y));
          expect(
            story.dialogue.y + story.dialogue.height,
            lessThan(story.dialoguePanel.y + story.dialoguePanel.height),
          );
          expect(tester.takeException(), isNull);
          await capturePreview(
            tester,
            game,
            key,
            'garden-story-$line-${size.width.toInt()}',
          );
        }
        if (line == 13) {
          game.update(
            GardenStoryBackdrop.forbiddenReturnHoldDuration -
                GardenStoryBackdrop.treeHoldDuration,
          );
          expect(story.textIndex, 14);
        } else {
          if (line == 34) {
            expect(story.endingFadeOpacity, greaterThan(0));
            expect(story.dialogue.isMounted, isTrue);
            expect(finishes, 0);
            game.update(1.4);
            expect(story.endingFadeOpacity, closeTo(.5, .02));
            await capturePreview(tester, game, key, 'genesis-dialogue-fade');
            game.update(GardenStory.endingFadeDuration);
            expect(finishes, 1);
          }
          story.advance();
        }
      }
      expect(finishes, 1);
      story.advance();
      expect(finishes, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    },
  );
}
