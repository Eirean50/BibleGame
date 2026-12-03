import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/almanac_screen.dart';
import 'package:itlective/character_almanac.dart';
import 'package:itlective/main.dart';
import 'package:itlective/story_screen.dart';

Future<void> preview(WidgetTester tester, GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('GENESIS_PREVIEW')) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    await File('build/$name.png').writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  testWidgets(
    'Menu opens the almanac; all entries, filters, navigation and back work without starting a story',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 960);
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await Future.wait(
          almanacCharacters.map((c) => c.asset).toSet().map(Flame.images.load),
        );
      });
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(key: key, child: const OldTestamentApp()),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('open-almanac')));
      await tester.tap(find.byKey(const ValueKey('open-almanac')));
      await tester.pumpAndSettle();
      expect(find.byType(AlmanacScreen), findsOneWidget);
      expect(find.byType(StoryScreen), findsNothing);
      for (final entry in almanacCharacters) {
        await tester.tap(find.widgetWithText(ChoiceChip, entry.chapter));
        await tester.pumpAndSettle();
        final card = find.byKey(ValueKey('character-${entry.id}'));
        await tester.ensureVisible(card);
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const ValueKey('almanac-name'))).data,
          entry.name,
        );
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('almanac-description')))
              .data,
          entry.description,
        );
        for (final reference in entry.references) {
          expect(find.text(reference), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        if (['cherubim', 'jesus', 'michael', 'lucifer'].contains(entry.id)) {
          await preview(tester, key, 'almanac-${entry.id}');
        }
      }
      await tester.tap(find.widgetWithText(ChoiceChip, 'Noah’s family'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('character-adam')), findsNothing);
      expect(find.byKey(const ValueKey('character-noah')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('character-shem')));
      await tester.pumpAndSettle();
      await preview(tester, key, 'almanac-desktop');
      await tester.ensureVisible(find.text('Next ›'));
      await tester.tap(find.text('Next ›'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('almanac-name'))).data,
        'Ham',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(AlmanacScreen), findsNothing);
      expect(find.byKey(const ValueKey('open-almanac')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Narrow screens scroll to selected details and keep menu navigation reachable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await Future.wait(
          almanacCharacters.map((c) => c.asset).toSet().map(Flame.images.load),
        );
      });
      for (final size in [
        const Size(320, 568),
        const Size(568, 320),
        const Size(800, 600),
      ]) {
        tester.view.physicalSize = size;
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: const MaterialApp(
              debugShowCheckedModeBanner: false,
              home: AlmanacScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await preview(tester, key, 'almanac-roster-${size.width.toInt()}');
        await tester.tap(find.widgetWithText(ChoiceChip, 'Noah’s family'));
        await tester.pumpAndSettle();
        final ham = find.byKey(const ValueKey('character-ham'));
        await tester.ensureVisible(ham);
        await tester.tap(ham);
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const ValueKey('almanac-name'))).data,
          'Ham',
        );
        expect(
          find.byKey(const ValueKey('almanac-back')).hitTestable(),
          findsOneWidget,
        );
        await preview(tester, key, 'almanac-detail-${size.width.toInt()}');
        if (size.width < 720) {
          await tester.ensureVisible(find.text('Back to characters'));
          await tester.tap(find.text('Back to characters'));
          await tester.pumpAndSettle();
          expect(
            find.widgetWithText(ChoiceChip, 'All').hitTestable(),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    },
  );
}
