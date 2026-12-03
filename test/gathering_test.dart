import 'package:flame/game.dart';
import 'package:flame/events.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/gathering_game.dart';
import 'package:itlective/gathering_model.dart';
import 'package:itlective/sword_sound.dart';

import 'garden_story_test.dart' show capturePreview;
import 'wood_test_helpers.dart';

class _Game extends FlameGame with HasKeyboardHandlerComponents {
  _Game(GatheringGame scene) : super(children: [scene]);
}

class _Music extends SwordSound {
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
  test('A single broken bridge blocks crossing; two wood repair opens only that crossing', () {
    final m = GatheringModel();
    for (var y = 0; y < 12; y++) {
      expect(m.blocked((8, y)), isTrue);
    }
    expect(m.findPath((6, 5), (10, 2)), isNull);
    walkWood(m, (7, 6));
    m.interact(8.5, 6.5);
    advanceWood(m, .6);
    expect(m.bridgeRepaired, isFalse);
    expect(m.inventory, 0);
    chopWood(m, m.wood.first);
    expect(m.inventory, 1);
    walkWood(m, (7, 6));
    m.interact(8.5, 6.5);
    advanceWood(m, .6);
    expect(m.bridgeRepaired, isFalse);
    expect(m.inventory, 1);
    chopWood(m, m.wood[1]);
    expect(m.inventory, 2);
    walkWood(m, (7, 6));
    m.interact(8.5, 6.5);
    expect(m.phase, GatheringPhase.repairing);
    expect(m.inventory, 0);
    expect(m.interact(8.5, 6.5), isFalse);
    advanceWood(m, 1);
    expect(m.bridgeRepaired, isFalse);
    expect(m.blocked((8, 6)), isTrue);
    advanceWood(m, 1.1);
    expect(m.bridgeRepaired, isTrue);
    for (var y = 0; y < 12; y++) {
      expect(m.blocked((8, y)), y != 6);
    }
    final route = m.findPath(m.cell, (10, 2))!;
    expect(route.where((c) => c.$1 == 8), everyElement((8, 6)));
    walkWood(m, (10, 2));
    expect(m.x, greaterThan(9));
  });
  test(
    'Continuous movement cannot cross water, clip rocks or speed up diagonally',
    () {
      final m = GatheringModel();
      walkWood(m, (7, 6));
      for (var i = 0; i < 100; i++) {
        m.update(.025, moveX: 1);
        expect(m.canStand(m.x, m.y), isTrue);
      }
      expect(m.x, lessThan(8));
      walkWood(m, (3, 7));
      for (var i = 0; i < 100; i++) {
        m.update(.025, moveY: 1);
        expect(m.canStand(m.x, m.y), isTrue);
      }
      expect(m.y, lessThan(8));
      final straight = GatheringModel(), diagonal = GatheringModel();
      straight.update(.2, moveX: 1);
      diagonal.update(.2, moveX: 1, moveY: 1);
      expect(
        diagonal.distance(6.5, 5.5, diagonal.x, diagonal.y),
        closeTo(straight.x - 6.5, .00001),
      );
      final x = m.x, y = m.y;
      m.update(100, moveX: -1);
      expect(m.distance(x, y, m.x, m.y), lessThanOrEqualTo(.91));
    },
  );
  test('Left-click swing hits once at impact, misses distant wood, and blocks movement during the swing', () {
    final m = GatheringModel(), pile = GatheringWood((18, 1));
    m.interact(pile.x, pile.y);
    expect(m.phase, GatheringPhase.swinging);
    advanceWood(m, .6);
    expect(m.inventory, 0);
    final target = m.wood.first;
    m.interact(target.x, target.y);
    advanceWood(m, .6);
    expect(target.state, WoodState.available);
    walkWood(m, target.cell);
    m.interact(target.x, target.y);
    expect(m.inventory, 0);
    expect(m.interact(target.x, target.y), isFalse);
    final x = m.x;
    m.update(.15, moveX: 1);
    expect(m.x, x);
    expect(m.inventory, 0);
    m.update(.12);
    expect(m.inventory, 1);
    expect(target.state, WoodState.collected);
    advanceWood(m, .6);
    m.interact(target.x, target.y);
    advanceWood(m, .6);
    expect(m.inventory, 1);
  });
  test('The last two left-bank wood are reserved for bridge repair', () {
    final m = GatheringModel();
    expect(m.remainingLeftWood, 4);
    expect(m.interact(3.2, 2.5), isFalse);
    for (final pile in m.wood.take(2)) {
      chopWood(m, pile);
      expect(m.interact(3.2, 2.5), isTrue);
      expect(m.inventory, 0);
      expect(m.phase, GatheringPhase.building);
      expect(m.interact(3.2, 2.5), isFalse);
      advanceWood(m, 3.1);
    }
    expect(m.buildProgress, .25);
    expect(m.remainingLeftWood, 2);
    expect(m.interact(3.2, 2.5), isFalse);
    expect(m.message, 'Repair the bridge first!');
    for (final pile in m.wood.skip(2).take(2)) {
      chopWood(m, pile);
      expect(m.interact(3.2, 2.5), isFalse);
      expect(m.message, 'Repair the bridge first!');
    }
    expect(m.inventory, 2);
    expect(m.remainingLeftWood, 0);
    expect(m.buildProgress, .25);
    walkWood(m, (7, 6));
    m.interact(8.5, 6.5);
    expect(m.inventory, 0);
    advanceWood(m, 2.1);
    expect(m.bridgeRepaired, isTrue);
    for (final pile in m.wood.skip(4)) {
      chopWood(m, pile);
      expect(m.interact(3.2, 2.5), isTrue);
      advanceWood(m, 3.1);
    }
    expect(m.won, isTrue);
    expect(m.buildProgress, 1);
  });
  test('A full bag leaves wood available until Noah spends a load', () {
    final m = GatheringModel();
    repairWoodBridge(m);
    final available = m.wood
        .where((w) => w.state == WoodState.available)
        .toList();
    for (final pile in available.take(GatheringModel.carryCapacity)) {
      chopWood(m, pile);
    }
    expect(m.inventory, GatheringModel.carryCapacity);
    final next = available[GatheringModel.carryCapacity];
    chopWood(m, next);
    expect(m.inventory, GatheringModel.carryCapacity);
    expect(next.state, WoodState.available);
    expect(m.message, contains('Bag full!'));
    m.interact(3.2, 2.5);
    expect(m.inventory, GatheringModel.carryCapacity - 1);
    advanceWood(m, 3.1);
    chopWood(m, next);
    expect(next.state, WoodState.collected);
    expect(m.inventory, GatheringModel.carryCapacity);
  });
  test('Eight wood finish all Ark stages gradually after bridge repair', () {
    final m = GatheringModel();
    repairWoodBridge(m);
    var stage = 0;
    for (final pile
        in m.wood.where((w) => w.state == WoodState.available).toList()) {
      chopWood(m, pile);
      expect(m.inventory, 1);
      m.interact(3.2, 2.5);
      stage++;
      expect(m.inventory, 0);
      expect(m.interact(3.2, 2.5), isFalse);
      advanceWood(m, 1.5);
      expect(m.buildProgress, closeTo((stage - .5) / 8, .003));
      expect(m.won, isFalse);
      advanceWood(m, 1.6);
      expect(m.buildProgress, stage / 8);
    }
    expect(m.won, isTrue);
    expect(m.collectedCount, m.totalWood);
    expect(m.inventory, 0);
  });
  testWidgets(
    'WASD moves Noah, primary click swings, touch hold moves and pause clears input',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 760);
      addTearDown(tester.view.reset);
      final music = _Music();
      // Use the actual sound lifecycle stub for this scene.
      final play = GatheringGame(music: music);
      final game = _Game(play);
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
        for (var i = 0; i < 500 && !play.isMounted; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
      });
      expect(play.isMounted, isTrue);
      game.pauseEngine();
      game.update(1.3);
      expect(play.model.elapsed, 0);
      for (final viewport in [
        const Size(1200, 760),
        const Size(568, 320),
        const Size(320, 568),
      ]) {
        tester.view.physicalSize = viewport;
        await tester.pump();
        expect(play.beginButton.bottom, lessThan(viewport.height));
        await capturePreview(
          tester,
          game,
          key,
          'gathering-script-${viewport.width.toInt()}',
        );
      }
      tester.view.physicalSize = const Size(1200, 760);
      await tester.pump();
      await tester.tapAt(play.beginButton.center);
      expect(play.scriptIntro, isFalse);
      expect(play.intro, isTrue);
      await tester.tapAt(play.beginButton.center);
      await capturePreview(tester, game, key, 'manual-wood-start');
      for (final entry in [
        (LogicalKeyboardKey.keyA, -1.0, 0.0),
        (LogicalKeyboardKey.keyD, 1.0, 0.0),
        (LogicalKeyboardKey.keyW, 0.0, -1.0),
        (LogicalKeyboardKey.keyS, 0.0, 1.0),
      ]) {
        final x = play.model.x, y = play.model.y;
        await tester.sendKeyDownEvent(entry.$1);
        for (var i = 0; i < 10; i++) {
          game.update(.025);
        }
        expect(play.model.x - x, closeTo(entry.$2 * .9, .01));
        expect(play.model.y - y, closeTo(entry.$3 * .9, .01));
        if (entry.$2 != 0) {
          await capturePreview(
            tester,
            game,
            key,
            entry.$2 < 0 ? 'noah-walking-left' : 'noah-walking-right',
          );
        }
        await tester.sendKeyUpEvent(entry.$1);
        game.update(.025);
        expect(play.model.moving, isFalse);
      }
      final pile = play.model.wood.first;
      walkWood(play.model, pile.cell);
      await tester.tapAt(
        play.woodTapPoint(pile),
        buttons: kSecondaryMouseButton,
        kind: PointerDeviceKind.mouse,
      );
      expect(play.model.phase, GatheringPhase.idle);
      await tester.tapAt(
        play.woodTapPoint(pile),
        kind: PointerDeviceKind.mouse,
      );
      expect(play.model.phase, GatheringPhase.swinging);
      expect(play.model.inventory, 0);
      game.update(.15);
      await capturePreview(tester, game, key, 'manual-wood-swing');
      game.update(.15);
      expect(play.model.inventory, 1);
      game.update(.25);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
      await tester.tapAt(play.pauseButton.center);
      expect(play.paused, isTrue);
      final x = play.model.x;
      game.update(.25);
      expect(play.model.x, x);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
      await tester.tapAt(play.beginButton.center);
      game.update(.1);
      expect(play.model.x, x);
      for (final viewport in [const Size(568, 320), const Size(320, 568)]) {
        tester.view.physicalSize = viewport;
        await tester.pump();
        final gesture = await tester.startGesture(
          play.movementButton(3).center,
        );
        await tester.pump(const Duration(milliseconds: 110));
        final before = play.model.x;
        for (var i = 0; i < 8; i++) {
          game.update(.025);
        }
        expect(play.model.x, greaterThan(before));
        await gesture.up();
        final after = play.model.x;
        game.update(.15);
        expect(play.model.x, after);
        await capturePreview(
          tester,
          game,
          key,
          'manual-wood-${viewport.width.toInt()}',
        );
      }
      play.pauseAudio();
      final elapsed = play.model.elapsed;
      game.update(.25);
      expect(play.model.elapsed, elapsed);
      play.resumeAudio();
      tester.view.physicalSize = const Size(1200, 760);
      await tester.pump();
      chopWood(play.model, play.model.wood[1]);
      walkWood(play.model, (7, 6));
      await tester.tapAt(play.bridgeHintBounds!.center);
      expect(play.model.phase, GatheringPhase.repairing);
      game.update(.25);
      await capturePreview(tester, game, key, 'manual-bridge-repair');
      advanceWood(play.model, 2);
      await capturePreview(tester, game, key, 'manual-bridge-fixed');
      expect(play.model.bridgeRepaired, isTrue);
      play.restart();
      expect(play.model.bridgeRepaired, isFalse);
      expect(play.model.inventory, 0);
      chopWood(play.model, play.model.wood.first);
      await tester.tapAt(play.worldToScreen(3.2, 2.5));
      expect(play.model.phase, GatheringPhase.building);
      expect(play.model.inventory, 0);
      expect(play.model.arkWood, 1);
      advanceWood(play.model, 1.5);
      expect(play.model.buildProgress, greaterThan(0));
      await capturePreview(tester, game, key, 'ark-click-build');
      play.disposeScene();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
      expect(music.disposals, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
