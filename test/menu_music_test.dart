import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/main_menu_screen.dart';
import 'package:itlective/menu_music.dart';
import 'package:itlective/story_chapter.dart';
import 'package:itlective/story_screen.dart';
import 'package:itlective/ui_click_sound.dart';

class _StuckMusic extends MenuMusic {
  final pending = Completer<void>();
  @override
  Future<void> start() => pending.future;
  @override
  Future<void> stop() => pending.future;
  @override
  Future<void> dispose() async {}
}

class _Routes extends NavigatorObserver {
  Route<dynamic>? latest;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    latest = route;
  }
}

class _MenuMusic extends MenuMusic {
  bool playing = false;
  bool disposed = false;
  @override
  Future<void> start() async => playing = true;
  @override
  Future<void> stop() async => playing = false;
  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  testWidgets(
    'Play and every story open immediately even when audio never completes',
    (tester) async {
      final routes = _Routes();
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [routes],
          home: MainMenuScreen(music: _StuckMusic()),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(MainMenuScreen));
      for (final chapter in <StoryChapter?>[null, ...StoryChapter.values]) {
        final button = chapter == null
            ? find.text('Play')
            : find.byKey(ValueKey('chapter-${chapter.name}'));
        await tester.ensureVisible(button);
        final previous = routes.latest;
        await tester.tap(button);
        expect(routes.latest, isNot(same(previous)));
        final screen = (routes.latest! as MaterialPageRoute).builder(context);
        expect(screen, isA<StoryScreen>());
        expect((screen as StoryScreen).chapter, chapter);
        // Verify navigation synchronously before the game route is built.
        Navigator.of(context).pop();
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      unawaited(UiClickSound.dispose());
      await tester.pump();
    },
  );
  test('Menu loop retries blocked playback, reuses one player and cancels late starts', () async {
    final bytes = await rootBundle.load('assets/audio/menu_music.wav');
    expect(bytes.getUint32(24, Endian.little), 44100);
    expect(bytes.getUint32(40, Endian.little) / 88200, closeTo(35.556, .002));
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    final events = <MethodChannel>[];
    var blockResume = true;
    const channel = MethodChannel('xyz.luan/audioplayers');
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      final id = (call.arguments as Map)['playerId'];
      if (call.method == 'create') {
        final eventChannel = MethodChannel('xyz.luan/audioplayers/events/$id');
        events.add(eventChannel);
        messenger.setMockMethodCallHandler(eventChannel, (_) async => null);
      }
      if (call.method == 'setSourceUrl') {
        messenger.handlePlatformMessage(
          'xyz.luan/audioplayers/events/$id',
          const StandardMethodCodec().encodeSuccessEnvelope({
            'event': 'audio.onPrepared',
            'value': true,
          }),
          (_) {},
        );
      }
      if (call.method == 'resume' && blockResume) {
        blockResume = false;
        throw PlatformException(code: 'NotAllowedError');
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      for (final event in events) {
        messenger.setMockMethodCallHandler(event, null);
      }
    });
    final music = MenuMusic();
    await music.start(); // Browser initially blocks autoplay.
    await music.start(); // First user interaction retries.
    await music.start(); // Repeated taps must not restart the loop.
    expect(calls.where((c) => c.method == 'resume'), hasLength(2));
    expect(calls.where((c) => c.method == 'create'), hasLength(1));
    expect(
      (calls.singleWhere((c) => c.method == 'setReleaseMode').arguments
          as Map)['releaseMode'],
      'ReleaseMode.loop',
    );
    expect(
      (calls.singleWhere((c) => c.method == 'setVolume').arguments
          as Map)['volume'],
      .38,
    );
    await music.stop();
    expect(calls.last.method, 'pause');
    await Future.wait([music.start(), music.stop()]);
    expect(calls.where((c) => c.method == 'resume'), hasLength(2));
    await music.start();
    expect(calls.where((c) => c.method == 'resume'), hasLength(3));
    await music.dispose();
    final count = calls.length;
    await music.start();
    expect(calls, hasLength(count));
  });

  testWidgets(
    'Menu mute and lifecycle preserve music choice; Almanac keeps the loop',
    (tester) async {
      final music = _MenuMusic();
      await tester.pumpWidget(MaterialApp(home: MainMenuScreen(music: music)));
      await tester.pumpAndSettle();
      expect(music.playing, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(music.playing, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(music.playing, isTrue);
      await tester.tap(find.byKey(const ValueKey('menu-music')));
      await tester.pump();
      expect(music.playing, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(music.playing, isFalse);
      await tester.tap(find.byKey(const ValueKey('menu-music')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('open-almanac')));
      await tester.tap(find.byKey(const ValueKey('open-almanac')));
      await tester.pumpAndSettle();
      expect(music.playing, isTrue);
      await tester.pumpWidget(const SizedBox());
      expect(music.disposed, isTrue);
      unawaited(UiClickSound.dispose());
      await tester.pump();
    },
  );
}
