import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/actark_video_overlay.dart';
import 'package:itlective/boarding_video_overlay.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'fake_video_platform.dart';

void main() {
  late FakeVideoPlatform platform;
  setUp(() {
    final previous = VideoPlayerPlatform.instance;
    platform = FakeVideoPlatform();
    VideoPlayerPlatform.instance = platform;
    addTearDown(() => VideoPlayerPlatform.instance = previous);
  });
  Future<void> mount(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(MaterialApp(home: child));
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  String text(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('actark-dialogue'))).data!;

  testWidgets(
    'Boarding waits for the video and full dialogue, fades, then continues once',
    (tester) async {
      var count = 0;
      await mount(tester, BoardingVideoOverlay(onFinished: () => count++));
      await tester.pump(const Duration(seconds: 20));
      expect(count, 0);
      platform.streams[0]!.add(VideoEvent(eventType: VideoEventType.completed));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(count, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 10));
      expect(count, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(count, 1);
      await tester.pump(const Duration(seconds: 20));
      expect(count, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Actark loops with audio through every unnumbered verse and stays on the final passage',
    (tester) async {
      expect(
        (await rootBundle.load(ActArkVideoOverlay.asset)).lengthInBytes,
        greaterThan(0),
      );
      await mount(tester, const ActArkVideoOverlay());
      expect(platform.sources.single.asset, ActArkVideoOverlay.asset);
      expect(platform.looping[0], isTrue);
      expect(platform.volumes[0], 1);
      await tester.pump(const Duration(seconds: 2));
      final panel = tester.getRect(
        find.byKey(const ValueKey('actark-dialogue-panel')),
      );
      expect(text(tester).length, lessThan(actArkScript.first.text.length));
      // First tap reveals this verse; the next advances without restarting video.
      await tester.tapAt(const Offset(30, 80));
      await tester.pump();
      expect(text(tester), actArkScript.first.text);
      for (var i = 0; i < actArkScript.length; i++) {
        if (i > 0) {
          await tester.sendKeyEvent(LogicalKeyboardKey.space);
          await tester.pump(const Duration(seconds: 10));
        }
        expect(text(tester), actArkScript[i].text);
        expect(RegExp(r'\d').hasMatch(text(tester)), isFalse);
        expect(find.text('Genesis 7:${17 + i}'), findsOneWidget);
        expect(
          tester.getRect(find.byKey(const ValueKey('actark-dialogue-panel'))),
          panel,
        );
      }
      await tester.tapAt(const Offset(30, 80));
      await tester.pump(const Duration(seconds: 30));
      expect(text(tester), actArkScript.last.text);
      expect(platform.sources, hasLength(1));
      expect(platform.looping[0], isTrue);
      expect(platform.playing, contains(0));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(platform.playing, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(platform.playing, contains(0));
      expect(text(tester), actArkScript.last.text);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      expect(platform.disposed, contains(0));
    },
  );

  testWidgets('Long verses fit mobile dialogue without resizing the panel', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final size in [const Size(320, 568), const Size(568, 320)]) {
      tester.view.physicalSize = size;
      await mount(tester, const ActArkVideoOverlay());
      await tester.pump(const Duration(seconds: 12));
      final panel = tester.getRect(
        find.byKey(const ValueKey('actark-dialogue-panel')),
      );
      for (var i = 0; i < actArkScript.length; i++) {
        if (i > 0) {
          await tester.tapAt(const Offset(20, 60));
          await tester.pump(const Duration(seconds: 12));
        }
        final textFinder = find.byKey(const ValueKey('actark-dialogue'));
        final displayed = tester.widget<Text>(textFinder);
        final textBounds = tester.getRect(textFinder);
        final measure = TextPainter(
          text: TextSpan(text: displayed.data, style: displayed.style),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: textBounds.width);
        expect(measure.height, lessThanOrEqualTo(textBounds.height));
        measure.dispose();
        expect(
          tester.getRect(find.byKey(const ValueKey('actark-dialogue-panel'))),
          panel,
        );
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });
}
