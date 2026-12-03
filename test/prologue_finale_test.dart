import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/level1.dart';
import 'package:itlective/old_testament_game.dart';
import 'package:itlective/prologue_cinematics.dart';
import 'package:itlective/sword_sound.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'fake_video_platform.dart';

class _Sound extends SwordSound {
  int plays = 0;
  @override
  Future<void> play() async {
    plays++;
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<void> setGain(double value) async {}
}

class _Game extends FlameGame with HasKeyboardHandlerComponents {
  _Game(Level1 level) : super(children: [level]);
}

Future<_Game> _mountBattle(WidgetTester tester, Level1 level) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(960, 540);
  addTearDown(tester.view.reset);
  final game = _Game(level);
  await tester.pumpWidget(MaterialApp(home: GameWidget(game: game)));
  await tester.runAsync(() async {
    for (var i = 0; i < 500 && !level.isMounted; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump();
    }
  });
  expect(level.isMounted, isTrue);
  game.pauseEngine();
  await tester.pumpAndSettle();
  return game;
}

Future<void> capture(WidgetTester tester, Level1 level, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_FINALE')) return;
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    level.renderTree(Canvas(recorder));
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      level.width.ceil(),
      level.height.ceil(),
    );
    final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    await File('build/finale-$name.png')
        .writeAsBytes(data.buffer.asUint8List());
    image.dispose();
    picture.dispose();
  });
}

void main() {
  testWidgets(
    'Prologue routes reach boss, fall, hell and fading Genesis in order',
    (tester) async {
      final game = OldTestamentGame(playWarVideo: false);
      await tester.pumpWidget(
        MaterialApp(
          home: GameWidget(
            game: game,
            overlayBuilderMap: {
              for (final name in [
                OldTestamentGame.faceoffOverlay,
                OldTestamentGame.luciferFallOverlay,
                OldTestamentGame.hellOverlay,
              ])
                name: (_, _) => const SizedBox(),
            },
          ),
        ),
      );
      Future<void> until(bool Function() ready) async {
        await tester.runAsync(() async {
          for (var i = 0; i < 600 && !ready(); i++) {
            if (game.isLoaded) game.update(0);
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        expect(ready(), isTrue);
      }

      await until(() => game.isLoaded && game.router.isMounted);
      game.pauseEngine();
      game.router.pushReplacementNamed('faceoff');
      await until(
        () => game.overlays.isActive(OldTestamentGame.faceoffOverlay),
      );
      game.finishFaceoff();
      await until(
        () => game.descendants().whereType<Level1>().any(
          (level) => level.bossMode && level.isMounted,
        ),
      );
      expect(game.router.currentRoute.name, 'boss');
      game.finishFaceoff(); // Stale callbacks cannot skip the fight.
      expect(game.router.currentRoute.name, 'boss');
      final boss = game.descendants().whereType<Level1>().firstWhere(
        (l) => l.bossMode,
      );
      game.update(1.3);
      boss.enemy.takeDamage(10000);
      game.update(0);
      game.update(1.4);
      await until(
        () => game.overlays.isActive(OldTestamentGame.luciferFallOverlay),
      );
      game.finishLuciferFall();
      await until(() => game.overlays.isActive(OldTestamentGame.hellOverlay));
      game.finishHell();
      await until(
        () =>
            game.router.currentRoute.name == 'intro' && game.cutscene.isMounted,
      );
      expect(game.cutscene.fadeIn, isTrue);
      game.update(1.6);
      expect(game.cutscene.isNarrationVisible, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
    },
  );
  testWidgets(
    'Both victories celebrate; only heaven quakes and continues once',
    (tester) async {
      var completed = 0;
      final explosion = _Sound();
      final level = Level1(
        reinforcements: 1,
        secondWaveSize: 0,
        swordSound: _Sound(),
        enemySound: _Sound(),
        ambienceSound: _Sound(),
        defeatSound: _Sound(),
        explosionSound: explosion,
        onVictory: () => completed++,
      );
      final game = await _mountBattle(tester, level);
      void win() {
        for (final enemy in level.devilTeam) {
          enemy.takeDamage(10000);
        }
        game.update(0);
      }

      win();
      expect(level.isCelebrating, isTrue);
      expect(level.player.victoryFrames, isNotEmpty);
      level.attack();
      expect(level.player.isAttacking, isFalse);
      await capture(tester, level, 'victory');
      game.update(2.3);
      expect(level.isTransitioningToHeaven, isTrue);
      game.update(2);
      expect(level.isInHeaven, isTrue);
      game.update(2);
      expect(level.player.health, 100);
      expect(level.player.victoryFrames, isNull);
      expect(explosion.plays, 0);
      expect(completed, 0);
      win();
      game.update(2.25);
      expect(level.isQuaking, isTrue);
      expect(explosion.plays, 1);
      game.update(1.5);
      expect(level.victoryFade, greaterThan(0));
      game.update(1);
      game.update(10);
      expect(completed, 1);
      expect(explosion.plays, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Boss health, bounded reinforcements, retry and main-boss victory',
    (tester) async {
      var completed = 0;
      final level = Level1(
        bossMode: true,
        reinforcements: 0,
        secondWaveSize: 0,
        heavenBattleEnabled: false,
        onVictory: () => completed++,
        swordSound: _Sound(),
        enemySound: _Sound(),
        ambienceSound: _Sound(),
        defeatSound: _Sound(),
        explosionSound: _Sound(),
      );
      final game = await _mountBattle(tester, level);
      game.update(1.3);
      expect(level.enemy, isA<LuciferEnemy>());
      expect(level.player.health, Level1.michaelBossHealth);
      expect(level.enemy.health, Level1.luciferBossHealth);
      expect(level.children.whereType<BossHealthHud>(), hasLength(1));
      await capture(tester, level, 'boss');
      for (var i = 0; i < 450; i++) {
        game.update(.1);
        level.player.restoreHealth();
        level.enemy.restoreHealth();
      }
      expect(level.allies, isNotEmpty);
      expect(level.additionalEnemies, isNotEmpty);
      expect(level.allies.length, lessThanOrEqualTo(4));
      expect(level.additionalEnemies.length, lessThanOrEqualTo(4));
      level.player.takeDamage(10000);
      game.update(0);
      expect(completed, 0);
      level.restartBattle();
      game.update(0);
      expect(level.player.health, 1000);
      expect(level.enemy.health, 1500);
      expect(level.allies, isEmpty);
      for (var i = 0; i < 81; i++) {
        game.update(.1);
      }
      expect(level.additionalEnemies, isNotEmpty);
      level.enemy.takeDamage(10000);
      game.update(0);
      expect(level.isCelebrating, isTrue);
      game.update(1.4);
      game.update(20);
      expect(completed, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Faceoff completes automatically with no dialogue; hell reads then fades once',
    (tester) async {
      final previous = VideoPlayerPlatform.instance;
      final platform = FakeVideoPlatform();
      VideoPlayerPlatform.instance = platform;
      addTearDown(() => VideoPlayerPlatform.instance = previous);
      var movies = 0, endings = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PrologueMovie(name: 'faceoff', onFinished: () => movies++),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 2));
      expect(
        platform.sources.single.asset,
        'assets/images/prepared/faceoff.mp4',
      );
      expect(platform.volumes[0], 1);
      expect(
        find.byKey(const ValueKey('faceoff-dialogue-panel')),
        findsNothing,
      );
      platform.streams[0]!.add(VideoEvent(eventType: VideoEventType.completed));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(movies, 1);
      await tester.pumpWidget(
        MaterialApp(home: HellSceneOverlay(onFinished: () => endings++)),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      final panel = tester.getRect(
        find.byKey(const ValueKey('hell-dialogue-panel')),
      );
      for (var i = 0; i < luciferFallDialogue.length; i++) {
        await tester.pump(const Duration(seconds: 10));
        expect(
          tester.widget<Text>(find.byKey(const ValueKey('hell-dialogue'))).data,
          luciferFallDialogue[i].text,
        );
        expect(
          tester.getRect(find.byKey(const ValueKey('hell-dialogue-panel'))),
          panel,
        );
        await tester.tapAt(const Offset(300, 100));
        await tester.pump();
      }
      expect(endings, 0);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(endings, 1);
      expect(platform.sources, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    },
  );
}
