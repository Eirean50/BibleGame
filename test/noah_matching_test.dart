import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/gathering_game.dart';
import 'package:itlective/animal_species.dart';
import 'package:itlective/noah_matching_game.dart';
import 'package:itlective/noah_matching_model.dart';
import 'package:itlective/old_testament_game.dart';
import 'package:itlective/story_chapter.dart';
import 'package:itlective/sword_sound.dart';

import 'garden_story_test.dart' show capturePreview;
import 'wood_test_helpers.dart';

class _Sound extends SwordSound {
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

void advance(NoahMatchingModel model, double seconds) {
  for (var i = 0; i < (seconds * 40).ceil(); i++) {
    model.update(.025);
  }
}

Future<void> mountGame(
  WidgetTester tester,
  FlameGame game,
  bool Function() ready,
) async {
  await tester.runAsync(() async {
    for (var i = 0; i < 600 && !ready(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump();
      if (game.isLoaded) game.update(0);
    }
  });
  expect(ready(), isTrue);
  game.pauseEngine();
}

void main() {
  test('Random cards always contain one partner, with varied slots and six animal rounds', () {
    final slots = <int>{}, firstAnimals = <GatheringSpecies>{};
    for (var seed = 0; seed < 40; seed++) {
      final model = NoahMatchingModel(random: Random(seed));
      firstAnimals.add(model.animal.species);
      final seen = <GatheringSpecies>{};
      for (var round = 0; round < 6; round++) {
        seen.add(model.animal.species);
        expect(model.cards.length, 3);
        expect(model.cards.map((c) => c.species).toSet().length, 3);
        expect(
          model.cards
              .where(
                (c) =>
                    c.species == model.animal.species &&
                    c.sex != model.animal.sex,
              )
              .length,
          1,
        );
        slots.add(model.correctIndex);
        advance(model, 4.2);
        expect(model.canChoose, isTrue);
        expect(model.choose(model.correctIndex), NoahCardResult.correct);
        expect(model.matchedCount, round + 1);
        expect(model.message, 'Animal matched!');
        expect(model.pointsRight, isTrue);
        expect(model.choose(model.correctIndex), NoahCardResult.ignored);
        advance(model, 5.9);
      }
      expect(seen.length, 6);
      expect(model.complete, isTrue);
    }
    expect(slots, {0, 1, 2});
    expect(firstAnimals.length, 6);
  });
  test('No cards before arrival and pointing; wrong answers preserve the same round', () {
    final model = NoahMatchingModel(random: Random(2));
    final animal = model.animal, cards = List.of(model.cards);
    expect(model.cardsVisible, isFalse);
    expect(model.choose(model.correctIndex), NoahCardResult.ignored);
    advance(model, 2.65);
    expect(model.phase, NoahMatchPhase.pointing);
    expect(model.pointsRight, isFalse);
    advance(model, .7);
    expect(model.cardsVisible, isTrue);
    expect(
      model.choose(model.correctIndex),
      NoahCardResult.ignored,
      reason: 'Wait for all cards to appear',
    );
    advance(model, .8);
    final wrong = (model.correctIndex + 1) % 3;
    expect(model.choose(wrong), NoahCardResult.wrong);
    expect(model.matchedCount, 0);
    expect(model.pointsRight, isFalse);
    expect(model.choose(model.correctIndex), NoahCardResult.ignored);
    advance(model, 1);
    expect(model.cards, cards);
    expect(model.animal, same(animal));
    expect(model.choose(wrong), NoahCardResult.ignored);
    expect(model.choose(model.correctIndex), NoahCardResult.correct);
    expect(model.partnerVisible, isTrue);
    expect(model.partner.species, animal.species);
    expect(model.partner.sex, isNot(animal.sex));
    advance(model, 1.3);
    expect(model.phase, NoahMatchPhase.matched);
    expect(model.partnerArrivalProgress, closeTo(.5, .01));
    advance(model, 1.4);
    expect(model.phase, NoahMatchPhase.departing);
    expect(model.partnerArrivalProgress, 1);
    expect(model.partnerVisible, isTrue);
  });
  testWidgets(
    'Arrival, Noah gestures, three cards, retry, responsive controls and audio cleanup',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 760);
      addTearDown(tester.view.reset);
      final music = _Sound(), buzz = _Sound();
      final scene = NoahMatchingGame(
        model: NoahMatchingModel(random: Random(7)),
        music: music,
        errorSound: buzz,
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
      await mountGame(tester, game, () => scene.isMounted);
      expect(music.plays, 1);
      game.update(.25);
      expect(scene.model.elapsed, 0);
      scene.choose(scene.model.correctIndex);
      expect(scene.model.matchedCount, 0);
      for (final viewport in [
        const Size(1200, 760),
        const Size(568, 320),
        const Size(320, 568),
      ]) {
        tester.view.physicalSize = viewport;
        await tester.pump();
        for (var i = 0; i < 4; i++) {
          game.update(.25);
        }
        expect(scene.model.elapsed, 0);
        await capturePreview(
          tester,
          game,
          key,
          'matching-script-${viewport.width.toInt()}',
        );
      }
      tester.view.physicalSize = const Size(1200, 760);
      await tester.pump();
      await tester.tapAt(scene.introButton.center);
      expect(scene.intro, isFalse);
      for (var i = 0; i < 55; i++) {
        game.update(.025);
      }
      await capturePreview(tester, game, key, 'noah-match-arrival');
      await tester.tapAt(scene.cardBounds(scene.model.correctIndex).center);
      expect(scene.model.matchedCount, 0);
      while (scene.model.phase == NoahMatchPhase.entering) {
        game.update(.025);
      }
      await capturePreview(tester, game, key, 'noah-match-point-left');
      while (!scene.model.canChoose) {
        game.update(.025);
      }
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      for (final viewport in [
        const Size(1200, 760),
        const Size(568, 320),
        const Size(320, 568),
      ]) {
        tester.view.physicalSize = viewport;
        await tester.pump();
        for (var i = 0; i < 3; i++) {
          expect(scene.cardBounds(i).left, greaterThanOrEqualTo(0));
          expect(scene.cardBounds(i).right, lessThanOrEqualTo(viewport.width));
          expect(
            scene.cardBounds(i).bottom,
            lessThanOrEqualTo(viewport.height),
          );
          await mouse.moveTo(scene.cardBounds(i).center);
          await tester.pump();
          expect(scene.hoveredCard, i);
          expect(scene.hoveredFact, scene.model.cards[i].species.funFact);
          expect(scene.factBounds!.left, greaterThanOrEqualTo(0));
          expect(scene.factBounds!.right, lessThanOrEqualTo(viewport.width));
          expect(scene.factBounds!.top, greaterThanOrEqualTo(0));
          expect(scene.factBounds!.bottom, lessThan(scene.cardBounds(i).top));
          expect(scene.model.matchedCount, 0);
        }
        await capturePreview(
          tester,
          game,
          key,
          'noah-fun-fact-${viewport.width.toInt()}',
        );
        await mouse.moveTo(const Offset(2, 2));
        await tester.pump();
        expect(scene.hoveredFact, isNull);
        await capturePreview(
          tester,
          game,
          key,
          'noah-match-${viewport.width.toInt()}',
        );
        expect(tester.takeException(), isNull);
      }
      final wrong = (scene.model.correctIndex + 1) % 3;
      await mouse.removePointer();
      await tester.tapAt(scene.cardBounds(wrong).center);
      expect(buzz.plays, 1);
      expect(scene.model.matchedCount, 0);
      await capturePreview(tester, game, key, 'noah-match-wrong');
      await tester.tapAt(scene.pauseButton.center);
      expect(scene.paused, isTrue);
      expect(music.stops, 1);
      final elapsed = scene.model.elapsed;
      game.update(.25);
      expect(scene.model.elapsed, elapsed);
      await tester.tapAt(scene.resumeButton.center);
      expect(music.plays, 2);
      scene.pauseAudio();
      game.update(.25);
      expect(scene.model.elapsed, elapsed);
      scene.resumeAudio();
      expect(music.plays, 3);
      for (var i = 0; i < 40; i++) {
        game.update(.025);
      }
      tester.view.physicalSize = const Size(1200, 760);
      await tester.pump();
      await tester.tapAt(scene.cardBounds(scene.model.correctIndex).center);
      expect(scene.model.message, 'Animal matched!');
      expect(scene.model.pointsRight, isTrue);
      await capturePreview(tester, game, key, 'noah-match-correct');
      for (var i = 0; i < 52; i++) {
        game.update(.025);
      }
      await capturePreview(tester, game, key, 'noah-match-partner-arrival');
      while (scene.model.phase != NoahMatchPhase.departing) {
        game.update(.025);
      }
      for (var i = 0; i < 80; i++) {
        game.update(.025);
      }
      await capturePreview(tester, game, key, 'noah-match-ramp');
      for (var i = 0; i < 6000 && !scene.model.complete; i++) {
        if (scene.model.canChoose) scene.choose(scene.model.correctIndex);
        game.update(.025);
      }
      expect(scene.model.complete, isTrue);
      expect(scene.model.matchedCount, 6);
      await capturePreview(tester, game, key, 'noah-match-complete');
      await tester.tapAt(scene.replayButton.center);
      expect(scene.model.matchedCount, 0);
      expect(scene.model.phase, NoahMatchPhase.entering);
      for (var i = 0; i < 4; i++) {
        game.update(.25); // Complete the replay fade before inspecting pairs.
      }
      // Every species keeps a visible gap using the widest frame of either sex.
      final heights = <GatheringSpecies, double>{};
      for (final viewport in [
        const Size(1200, 760),
        const Size(320, 568),
        const Size(568, 320),
      ]) {
        tester.view.physicalSize = viewport;
        await tester.pump();
        for (final species in GatheringSpecies.values) {
          for (var seed = 0; seed < 1000; seed++) {
            scene.model = NoahMatchingModel(random: Random(seed));
            if (scene.model.animal.species == species) break;
          }
          expect(scene.model.animal.species, species);
          scene.intro = false;
          advance(scene.model, 4.2);
          scene.choose(scene.model.correctIndex);
          advance(scene.model, NoahMatchingModel.matchedDuration + .05);
          final leadWidth = scene.animalWidth(scene.model.animal);
          final tailWidth = scene.animalWidth(scene.model.partner);
          final frontLeft = scene.pairStopX - leadWidth / 2;
          final backRight = scene.pairStopX - scene.pairSpacing + tailWidth / 2;
          expect(frontLeft - backRight, closeTo(scene.pairClearance, .001));
          expect(
            scene.pairStopX - scene.pairSpacing - tailWidth / 2,
            greaterThanOrEqualTo(0),
          );
          expect(scene.pairStopX + leadWidth / 2, lessThan(viewport.width));
          expect(
            scene.departureEndX - scene.pairSpacing - tailWidth / 2,
            greaterThan(viewport.width),
          );
          if (viewport.width == 1200) heights[species] = scene.animalHeight;
          await capturePreview(
            tester,
            game,
            key,
            'noah-pair-${species.name}-${viewport.width.toInt()}',
          );
        }
      }
      expect(
        heights[GatheringSpecies.elephants]!,
        greaterThan(heights[GatheringSpecies.lions]!),
      );
      expect(
        heights[GatheringSpecies.giraffes]!,
        greaterThan(heights[GatheringSpecies.elephants]!),
      );
      scene.disposeScene();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
      expect(music.disposals, 1);
      expect(buzz.disposals, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Gathering victory continues once into Noah card matching', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 760);
    addTearDown(tester.view.reset);
    final game = OldTestamentGame(chapter: StoryChapter.gathering);
    await tester.pumpWidget(
      MaterialApp(
        home: GameWidget(
          game: game,
          overlayBuilderMap: {
            OldTestamentGame.boardingVideoOverlay: (_, _) => const SizedBox(),
            OldTestamentGame.actArkVideoOverlay: (_, _) => const SizedBox(),
          },
        ),
      ),
    );
    await mountGame(
      tester,
      game,
      () =>
          game.isLoaded &&
          game.descendants().whereType<GatheringGame>().any((s) => s.isMounted),
    );
    final gathering = game.descendants().whereType<GatheringGame>().single;
    gathering.begin();
    finishWoodGame(gathering.model);
    expect(gathering.model.won, isTrue);
    game.update(1);
    gathering.tapAt(gathering.beginButton.center);
    gathering.tapAt(gathering.beginButton.center);
    await mountGame(
      tester,
      game,
      () => game.descendants().whereType<NoahMatchingGame>().any(
        (s) => s.isMounted,
      ),
    );
    expect(game.router.currentRoute.name, 'noahMatching');
    expect(game.descendants().whereType<NoahMatchingGame>().length, 1);
    final scene = game.descendants().whereType<NoahMatchingGame>().single;
    expect(scene.intro, isTrue);
    scene.tapAt(scene.introButton.center);
    game.lifecycleStateChange(AppLifecycleState.paused);
    final elapsed = scene.model.elapsed;
    game.update(.2);
    expect(scene.model.elapsed, elapsed);
    game.lifecycleStateChange(AppLifecycleState.resumed);
    game.update(.2);
    expect(scene.model.elapsed, greaterThan(elapsed));
    for (var i = 0; i < 6000 && !scene.model.complete; i++) {
      if (scene.model.canChoose) scene.choose(scene.model.correctIndex);
      game.update(.1);
    }
    expect(scene.model.complete, isTrue);
    for (var i = 0; i < 30; i++) {
      game.update(.1);
    }
    await mountGame(
      tester,
      game,
      () =>
          game.router.currentRoute.name == 'boarding' &&
          game.overlays.isActive(OldTestamentGame.boardingVideoOverlay),
    );
    expect(game.descendants().whereType<NoahMatchingGame>(), isEmpty);
    game.finishBoarding();
    game.finishBoarding();
    await mountGame(
      tester,
      game,
      () =>
          game.router.currentRoute.name == 'actArk' &&
          game.overlays.isActive(OldTestamentGame.actArkVideoOverlay),
    );
    expect(
      game.overlays.isActive(OldTestamentGame.boardingVideoOverlay),
      isFalse,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });
}
