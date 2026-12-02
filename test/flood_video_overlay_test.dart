import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/flood_video_overlay.dart';
import 'package:itlective/sword_sound.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'fake_video_platform.dart';

class _Music extends SwordSound {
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
  late FakeVideoPlatform platform;
  setUp(() {
    final previous = VideoPlayerPlatform.instance;
    platform = FakeVideoPlatform();
    VideoPlayerPlatform.instance = platform;
    addTearDown(() => VideoPlayerPlatform.instance = previous);
  });

  Future<void> mount(WidgetTester tester, _Music music) async {
    await tester.pumpWidget(MaterialApp(home: FloodVideoOverlay(music: music)));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
  }

  String dialogue(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('flood-dialogue'))).data!;

  testWidgets(
    'Flood cannot be skipped; both lines play automatically over full-screen video',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(960, 540);
      addTearDown(tester.view.reset);
      expect(
        (await rootBundle.load(FloodVideoOverlay.asset)).lengthInBytes,
        greaterThan(0),
      );
      final music = _Music();
      await mount(tester, music);
      expect(platform.sources.single.asset, FloodVideoOverlay.asset);
      expect(platform.volumes[0], 0);
      expect(platform.mixesWithOthers, isTrue);
      expect(platform.looping[0], isFalse);
      expect(platform.playing, contains(0));
      expect(find.byType(OutlinedButton), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      expect(platform.volumes[0], 1);
      final partial = dialogue(tester);
      expect(partial, isNotEmpty);
      expect(partial.length, lessThan(floodScript.first.length));
      final originalPanel = tester.getRect(
        find.byKey(const ValueKey('flood-dialogue-panel')),
      );
      for (var i = 0; i < 5; i++) {
        await tester.tapAt(const Offset(480, 450));
      }
      await tester.pump();
      expect(dialogue(tester), partial);
      await tester.pump(const Duration(seconds: 8));
      expect(dialogue(tester), floodScript.first);
      expect(music.plays, 1);
      expect(music.gain, 1);
      // A short movie ending must not cut off the covenant dialogue.
      platform.streams[0]!.add(VideoEvent(eventType: VideoEventType.completed));
      await tester.pump();
      await tester.pump(const Duration(seconds: 15));
      expect(dialogue(tester), floodScript.last);
      expect(dialogue(tester), isNot(contains('18')));
      expect(
        tester.getRect(find.byKey(const ValueKey('flood-dialogue-panel'))),
        originalPanel,
      );
      for (final size in [
        const Size(960, 540),
        const Size(320, 568),
        const Size(568, 320),
      ]) {
        tester.view.physicalSize = size;
        await tester.pump();
        final movie = tester.getRect(find.byType(VideoPlayer));
        expect(movie.left, lessThanOrEqualTo(0));
        expect(movie.top, lessThanOrEqualTo(0));
        expect(movie.right, greaterThanOrEqualTo(size.width));
        expect(movie.bottom, greaterThanOrEqualTo(size.height));
        final panel = tester.getRect(
          find.byKey(const ValueKey('flood-dialogue-panel')),
        );
        final text = tester.getRect(
          find.byKey(const ValueKey('flood-dialogue')),
        );
        expect(text.bottom, lessThan(panel.bottom));
        expect(tester.takeException(), isNull);
      }
      await tester.pump(const Duration(seconds: 30));
      expect(dialogue(tester), floodScript.last);
      expect(music.plays, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      expect(music.disposals, 1);
      expect(platform.disposed, [0]);
    },
  );

  testWidgets('Backgrounding and buffering freeze narration and stop music', (
    tester,
  ) async {
    final music = _Music();
    await mount(tester, music);
    await tester.pump(const Duration(seconds: 3));
    final before = dialogue(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 20));
    expect(dialogue(tester), before);
    expect(music.stops, 1);
    expect(platform.playing, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(dialogue(tester).length, greaterThan(before.length));
    expect(music.plays, 2);
    platform.streams[0]!.add(
      VideoEvent(eventType: VideoEventType.bufferingStart),
    );
    await tester.pump();
    final buffered = dialogue(tester);
    await tester.pump(const Duration(seconds: 10));
    expect(dialogue(tester), buffered);
    expect(music.stops, 2);
    platform.streams[0]!.add(
      VideoEvent(eventType: VideoEventType.bufferingEnd),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(music.plays, 3);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(music.disposals, 1);
  });

  testWidgets(
    'Prepares silently behind the ark, then eases video and audio in together',
    (tester) async {
      final requested = ValueNotifier(false);
      final music = _Music();
      await tester.pumpWidget(
        MaterialApp(
          home: Stack(
            children: [
              const Text('Ark still visible'),
              FloodVideoOverlay(music: music, playbackRequested: requested),
            ],
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 10));
      expect(platform.sources.single.asset, FloodVideoOverlay.asset);
      expect(platform.playing, isEmpty);
      expect(platform.volumes[0], 0);
      expect(music.plays, 0);
      expect(find.byType(VideoPlayer), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      requested.value = true;
      await tester.pump();
      expect(platform.sources, hasLength(1));
      expect(platform.playing, contains(0));
      await tester.pump(const Duration(milliseconds: 1250));
      expect(platform.volumes[0], closeTo(.5, .01));
      expect(music.gain, closeTo(.5, .01));
      final opacity = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byType(VideoPlayer),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, closeTo(.5, .01));
      await tester.pump(const Duration(milliseconds: 1250));
      expect(platform.volumes[0], 1);
      expect(music.gain, 1);
      expect(music.plays, 1);
      await tester.pumpWidget(const SizedBox());
      requested.dispose();
      await tester.pump();
      expect(music.disposals, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Gathering opens once, after the whole movie, covenant reading hold and fade',
    (tester) async {
      final music = _Music();
      var finished = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: FloodVideoOverlay(music: music, onFinished: () => finished++),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 30));
      expect(dialogue(tester), floodScript.last);
      expect(finished, 0); // Dialogue alone cannot skip the remaining video.
      platform.streams[0]!.add(VideoEvent(eventType: VideoEventType.completed));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(finished, 0);
      await tester.pump(const Duration(milliseconds: 750));
      expect(music.gain, closeTo(.5, .01));
      expect(finished, 0);
      await tester.pump(const Duration(milliseconds: 750));
      expect(finished, 1);
      expect(music.stops, 1);
      await tester.pump(const Duration(seconds: 10));
      expect(finished, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(music.disposals, 1);
    },
  );

  testWidgets('Video failures offer retry instead of skipping the scene', (
    tester,
  ) async {
    final music = _Music();
    await mount(tester, music);
    await tester.pump(const Duration(seconds: 3));
    platform.streams[0]!.addError(
      PlatformException(code: 'decode_error', message: 'Invalid movie'),
    );
    await tester.pump();
    expect(find.text('Subukang muli'), findsOneWidget);
    expect(music.stops, 1);
    await tester.tap(find.text('Subukang muli'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(platform.sources, hasLength(2));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    expect(platform.disposed, [0]);
    expect(platform.playing, contains(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    expect(platform.disposed, [0, 1]);
    expect(tester.takeException(), isNull);
  });
}
