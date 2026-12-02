import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/main.dart';
import 'package:itlective/main_menu_screen.dart';
import 'package:itlective/creation_backdrop.dart';
import 'package:itlective/old_testament_game.dart';
import 'package:itlective/story_screen.dart';
import 'package:itlective/story_chapter.dart';
import 'package:itlective/eden_cutscene.dart';
import 'package:itlective/flood_video_overlay.dart';

import 'story_test_helpers.dart';
import 'fake_video_platform.dart';

import 'package:video_player_platform_interface/video_player_platform_interface.dart';

void main() {
  setUp(() {
    final previousVideoPlatform = VideoPlayerPlatform.instance;
    VideoPlayerPlatform.instance = FakeVideoPlatform();
    addTearDown(() => VideoPlayerPlatform.instance = previousVideoPlatform);
    final dispatcher =
        TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  });
  testWidgets('Story restarts after back and supports replay from Eden', (
    WidgetTester tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final fullscreenCalls = <bool>[];
    const display = MethodChannel('daloy/display');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(display, (
      call,
    ) async {
      fullscreenCalls.add(call.arguments as bool);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        display,
        null,
      ),
    );
    await tester.pumpWidget(const OldTestamentApp());
    await tester.tap(find.text('Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final game = tester
        .state<GameWidgetState<OldTestamentGame>>(
          find.byType(GameWidget<OldTestamentGame>),
        )
        .currentGame;
    await enterGenesis(tester, game);
    await tester.pump();
    // A running game schedules frames continuously; pause before settling.
    game.pauseEngine();
    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsNothing);
    expect(find.byTooltip('Bumalik sa menu'), findsOneWidget);
    expect(fullscreenCalls.last, isTrue);
    expect(game.isLoaded, isTrue);
    expect(game.backgroundColor(), const Color(0xFF090E20));
    expect(tester.takeException(), isNull);

    // Advance far enough to run the one-shot human formation before leaving.
    expect(game.cutscene.isMounted, isTrue);
    for (var tap = 0; tap < 30 && game.cutscene.textIndex < 13; tap++) {
      game.cutscene.advance();
    }
    game.update(0);
    game.update(1.3);
    game.update(10);
    expect(
      game
          .cutscene
          .backdrop
          .layers[CreationStage.people]!
          .humanCreation!
          .isFormed,
      isTrue,
    );

    await tester.tap(find.byTooltip('Bumalik sa menu'));
    await tester.pumpAndSettle();
    expect(find.byType(StoryScreen), findsNothing);
    expect(find.text('OLD TESTAMENT'), findsOneWidget);
    expect(fullscreenCalls.last, isFalse);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final replay = tester
        .state<GameWidgetState<OldTestamentGame>>(
          find.byType(GameWidget<OldTestamentGame>),
        )
        .currentGame;
    await enterGenesis(tester, replay);
    replay.pauseEngine();
    await tester.pumpAndSettle();
    expect(replay, isNot(same(game)));
    expect(replay.cutscene.isMounted, isTrue);
    expect(replay.cutscene.textIndex, 0);
    expect(replay.cutscene.isFinished, isFalse);
    expect(replay.cutscene.backdrop.revealed, isEmpty);
    expect(
      replay
          .cutscene
          .backdrop
          .layers[CreationStage.people]!
          .humanCreation!
          .currentStage,
      0,
    );
    for (var tap = 0; tap < 30 && replay.cutscene.textIndex < 13; tap++) {
      replay.cutscene.advance();
    }
    replay.update(0);
    replay.update(1.3);
    replay.update(2);
    await tester
        .pump(); // Paint all reloaded artwork, including the sky shader.
    final human =
        replay.cutscene.backdrop.layers[CreationStage.people]!.humanCreation!;
    expect(human.currentStage, greaterThan(0));
    expect(human.lightIntensity, greaterThan(0));
    expect(tester.takeException(), isNull);

    for (var tap = 0; tap < 6 && !replay.cutscene.isFinished; tap++) {
      replay.cutscene.advance();
    }
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 500; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        replay.update(0);
        await tester.pump();
        if (replay.router.currentRoute.isMounted &&
            replay.router.currentRoute.name == 'eden' &&
            replay.router.currentRoute.children.isNotEmpty) {
          break;
        }
      }
    });
    expect(replay.router.currentRoute.name, 'eden');
    await tester.tap(find.byTooltip('Ulitin ang cutscene'));
    await tester.pump();
    final restarted = tester
        .state<GameWidgetState<OldTestamentGame>>(
          find.byType(GameWidget<OldTestamentGame>),
        )
        .currentGame;
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 500; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
        if (restarted.isLoaded &&
            restarted.router.currentRoute.name == 'intro' &&
            restarted.cutscene.isMounted) {
          break;
        }
      }
    });
    restarted.pauseEngine();
    await tester.pumpAndSettle();
    expect(restarted, isNot(same(replay)));
    expect(restarted.cutscene.isMounted, isTrue);
    expect(restarted.router.currentRoute.name, 'intro');
    expect(
      restarted.overlays.isActive(OldTestamentGame.warVideoOverlay),
      isFalse,
    );
    expect(restarted.cutscene.textIndex, 0);
    expect(restarted.cutscene.backdrop.revealed, isEmpty);
    expect(tester.takeException(), isNull);

    // A previously completed story must not retain its old last line after a
    // VS Code hot reload adds a continuation.
    restarted.router.pushReplacementNamed('ending');
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 500; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
        restarted.update(0);
        if (restarted.router.currentRoute.name == 'ending' &&
            restarted.router.currentRoute.children.isNotEmpty) {
          break;
        }
      }
    });
    final reassembling = tester.binding.reassembleApplication();
    // Reassembly waits for a warm-up frame; the test clock must pump it.
    await tester.pump();
    await reassembling;
    await tester.pump();
    final reloaded = tester
        .state<GameWidgetState<OldTestamentGame>>(
          find.byType(GameWidget<OldTestamentGame>),
        )
        .currentGame;
    expect(reloaded, isNot(same(restarted)));
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 500; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
        if (reloaded.isLoaded && reloaded.cutscene.isMounted) break;
      }
    });
    reloaded.pauseEngine();
    await tester.pumpAndSettle();
    expect(reloaded.router.currentRoute.name, 'intro');
    expect(reloaded.cutscene.isFinished, isFalse);
    expect(reloaded.cutscene.textIndex, 0);
    expect(tester.takeException(), isNull);
    await tester.binding.handlePopRoute(); // Android/system back also exits.
    await tester.pumpAndSettle();
    expect(find.text('Play'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Menu visits play the opening clips; Genesis replay does not replay them.
    expect(
      (VideoPlayerPlatform.instance as FakeVideoPlatform).sources,
      hasLength(4),
    );
  });

  testWidgets('Main menu shows Play and framed Bible Stories shortcuts', (
    tester,
  ) async {
    await tester.pumpWidget(const OldTestamentApp());
    expect(find.text('OLD TESTAMENT'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('Bible Stories'), findsOneWidget);
    for (final chapter in StoryChapter.values) {
      expect(
        find.widgetWithText(OutlinedButton, chapter.label),
        findsOneWidget,
      );
    }
    for (final label in [
      'Pagsusulit at Trivia',
      'Talaan ng Lumang Tipan',
      'Mga Gantimpala',
      'Mga Setting',
    ]) {
      expect(find.text(label), findsNothing);
    }
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(HolySpiritEmblem), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(HeavenBackdrop),
        matching: find.byType(HolySpiritEmblem),
      ),
      findsOneWidget,
    );
  });

  for (final chapter in StoryChapter.values) {
    testWidgets('${chapter.label} shortcut opens its chapter directly', (
      tester,
    ) async {
      await tester.pumpWidget(const OldTestamentApp());
      final shortcut = find.byKey(ValueKey('chapter-${chapter.name}'));
      await tester.ensureVisible(shortcut);
      await tester.tap(shortcut);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      OldTestamentGame currentGame() => tester
          .state<GameWidgetState<OldTestamentGame>>(
            find.byType(GameWidget<OldTestamentGame>),
          )
          .currentGame;
      Future<void> waitForChapter(OldTestamentGame game) =>
          tester.runAsync(() async {
            for (var i = 0; i < 500; i++) {
              await Future<void>.delayed(const Duration(milliseconds: 10));
              await tester.pump();
              if (game.isLoaded &&
                  game.router.currentRoute.isMounted &&
                  (chapter != StoryChapter.noah ||
                      game.descendants().whereType<GardenEnding>().any(
                        (s) => s.isMounted,
                      ))) {
                break;
              }
            }
          });
      final game = currentGame();
      await waitForChapter(game);
      game.pauseEngine();
      expect(game.initialChapter, chapter);
      expect(game.router.currentRoute.name, chapter.route);
      if (chapter != StoryChapter.prologue) {
        expect(
          game.overlays.isActive(OldTestamentGame.warVideoOverlay),
          isFalse,
        );
        if (chapter != StoryChapter.flood) {
          expect(
            (VideoPlayerPlatform.instance as FakeVideoPlatform).sources,
            isEmpty,
          );
        }
      }
      if (chapter == StoryChapter.flood) {
        for (var i = 0; i < 5; i++) {
          await tester.pump();
        }
        final platform = VideoPlayerPlatform.instance as FakeVideoPlatform;
        expect(
          game.overlays.isActive(OldTestamentGame.floodVideoOverlay),
          isTrue,
        );
        expect(platform.sources.single.asset, FloodVideoOverlay.asset);
        expect(platform.playing, contains(0));
        await tester.pump(const Duration(seconds: 3));
        final line = tester
            .widget<Text>(find.byKey(const ValueKey('flood-dialogue')))
            .data!;
        expect(line, isNotEmpty);
        expect(floodScript.first, startsWith(line));
        await tester.tap(find.byTooltip('Ulitin ang cutscene'));
        await tester.pump();
        final replay = currentGame();
        await waitForChapter(replay);
        replay.pauseEngine();
        for (var i = 0; i < 5; i++) {
          await tester.pump();
        }
        expect(replay.router.currentRoute.name, 'flood');
        expect(replay, isNot(same(game)));
        expect(platform.sources, hasLength(2));
        expect(platform.sources.last.asset, FloodVideoOverlay.asset);
      }
      if (chapter == StoryChapter.noah) {
        final arrival = game.descendants().whereType<GardenEnding>().single;
        expect(arrival.noah.active, isTrue);
        expect(arrival.blackOpacity, 1);
        game.update(8);
        expect(arrival.noah.houseOpacity, 1);
        await tester.tap(find.byTooltip('Ulitin ang cutscene'));
        await tester.pump();
        final replay = currentGame();
        await waitForChapter(replay);
        replay.pauseEngine();
        expect(replay.router.currentRoute.name, 'noah');
        expect(replay, isNot(same(game)));
      }
      await tester.tap(find.byTooltip('Bumalik sa menu'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Bible Stories'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [
    const Size(320, 568),
    const Size(568, 320),
    const Size(1440, 900),
  ]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('Title screen at $size with text scale $textScale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(const OldTestamentApp());
        await tester.ensureVisible(find.text('Play'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getBottomRight(find.widgetWithText(FilledButton, 'Play')).dy,
          lessThanOrEqualTo(size.height - 24),
        );
        expect(find.text('Play').hitTestable(), findsOneWidget);
        await tester.ensureVisible(find.byKey(const ValueKey('chapter-flood')));
        await tester.pumpAndSettle();
        expect(find.text('Flood').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
