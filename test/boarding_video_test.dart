import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/boarding_video_overlay.dart';
import 'package:itlective/noah_matching_game.dart';
import 'package:itlective/sword_sound.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'fake_video_platform.dart';

class _Sound extends SwordSound {
  @override
  Future<void> play() async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<void> setGain(double value) async {}
}

void main() {
  late FakeVideoPlatform platform;
  setUp(() {
    final previous = VideoPlayerPlatform.instance;
    platform = FakeVideoPlatform();
    VideoPlayerPlatform.instance = platform;
    addTearDown(() => VideoPlayerPlatform.instance = previous);
  });

  test('Final animal must finish boarding before one automatic continuation; background pauses fade', () {
    var continued = 0;
    final scene = NoahMatchingGame(
      onContinue: () => continued++,
      music: _Sound(),
      errorSound: _Sound(),
    )..intro = false;
    for (var i = 0; i < 2000 && !scene.model.complete; i++) {
      if (scene.model.canChoose) scene.choose(scene.model.correctIndex);
      scene.update(.1);
      expect(continued, 0);
    }
    expect(scene.model.complete, isTrue);
    scene.pauseAudio();
    for (var i = 0; i < 40; i++) {
      scene.update(.1);
    }
    expect(continued, 0);
    scene.resumeAudio();
    for (var i = 0; i < 40; i++) {
      scene.update(.1);
    }
    expect(continued, 1);
    expect(scene.completionFade, 1);
    for (var i = 0; i < 40; i++) {
      scene.update(.1);
    }
    expect(continued, 1);
    scene.disposeScene();
  });

  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: BoardingVideoOverlay()));
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  testWidgets(
    'Boarding plays enhanced audio once, reveals fixed dialogue, pauses and cleans up',
    (tester) async {
      await mount(tester);
      expect(platform.sources.single.asset, BoardingVideoOverlay.asset);
      expect(platform.volumes[0], 1);
      expect(platform.looping[0], isFalse);
      expect(platform.playing, contains(0));
      await tester.pump(const Duration(seconds: 2));
      final panel = tester.getRect(
        find.byKey(const ValueKey('boarding-dialogue-panel')),
      );
      String text() => tester
          .widget<Text>(find.byKey(const ValueKey('boarding-dialogue')))
          .data!;
      final partial = text();
      expect(partial, isNotEmpty);
      expect(partial.length, lessThan(boardingDialogue.length));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await tester.pump(const Duration(seconds: 8));
      expect(text(), partial);
      expect(platform.playing, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(seconds: 8));
      expect(text(), boardingDialogue);
      expect(find.text('Genesis 7:1'), findsOneWidget);
      expect(
        tester.getRect(find.byKey(const ValueKey('boarding-dialogue-panel'))),
        panel,
      );
      platform.streams[0]!.add(VideoEvent(eventType: VideoEventType.completed));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(text(), boardingDialogue);
      expect(platform.sources, hasLength(1));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      expect(platform.disposed, contains(0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Blocked playback offers retry with audio instead of silently skipping the scene',
    (tester) async {
      platform.rejectAutoplay = true;
      await mount(tester);
      expect(find.byKey(const ValueKey('boarding-retry')), findsOneWidget);
      platform.rejectAutoplay = false;
      await tester.tap(find.byKey(const ValueKey('boarding-retry')));
      for (var i = 0; i < 8; i++) {
        await tester.pump();
      }
      expect(platform.playing, contains(1));
      expect(platform.volumes[1], 1);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      expect(platform.disposed, contains(0));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'Boarding dialogue remains readable on small portrait and landscape screens',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final size in [const Size(320, 568), const Size(568, 320)]) {
        tester.view.physicalSize = size;
        await mount(tester);
        await tester.pump(const Duration(seconds: 9));
        final bounds = tester.getRect(
          find.byKey(const ValueKey('boarding-dialogue-panel')),
        );
        expect(bounds.bottom, lessThanOrEqualTo(size.height));
        expect(find.text(boardingDialogue), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      }
    },
  );
}
