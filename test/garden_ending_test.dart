import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/eden_cutscene.dart';
import 'package:itlective/genesis_judgment_card.dart';

import 'garden_story_test.dart' show capturePreview;

void main() {
  testWidgets(
    'The clothed couple fades to black before the scripture appears',
    (tester) async {
      if (const bool.fromEnvironment('GENESIS_PREVIEW')) {
        await tester.runAsync(() async {
          final font = File('C:/Windows/Fonts/georgia.ttf');
          if (await font.exists()) {
            await (FontLoader(
              'Georgia',
            )..addFont(font.readAsBytes().then(ByteData.sublistView))).load();
          }
        });
      }
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(960, 540);
      addTearDown(tester.view.reset);
      final ending = GardenEnding();
      final game = FlameGame(children: [ending]);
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
        for (var i = 0; i < 500 && !ending.isMounted; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
      });
      expect(ending.isMounted, isTrue);
      game.pauseEngine();
      expect(ending.backdrop.flight.fullyClothed, isTrue);
      expect(ending.blackOpacity, 0);
      expect(ending.scriptureVisible, isFalse);
      await capturePreview(tester, game, key, 'genesis-wasteland-ending');
      game.update(GardenEnding.holdDuration + GardenEnding.fadeDuration / 2);
      expect(ending.blackOpacity, closeTo(.5, .01));
      expect(ending.textOpacity, 0);
      await capturePreview(tester, game, key, 'genesis-fade-black');
      game.update(GardenEnding.fadeDuration / 2);
      expect(ending.blackOpacity, 1);
      expect(ending.textOpacity, closeTo(0, .01));
      for (var section = 0; section < 4; section++) {
        game.update(GenesisJudgmentCard.sectionFadeDuration / 2);
        for (var index = 0; index < 4; index++) {
          expect(
            ending.card.sectionOpacity(index, ending.textOpacity),
            closeTo(
              index < section
                  ? 1
                  : index == section
                  ? .5
                  : 0,
              .01,
            ),
          );
        }
        await capturePreview(tester, game, key, 'genesis-reveal-$section');
        game.update(GenesisJudgmentCard.sectionFadeDuration / 2);
        if (section < 3) game.update(GenesisJudgmentCard.sectionPause);
      }
      expect(ending.textOpacity, 1);
      game.update(-1);
      expect(ending.textOpacity, 1);
      expect(genesisJudgmentText, contains('it grieved him to his heart.'));
      expect(genesisJudgmentReference, 'Genesis 6:5-7');
      for (final size in [
        const Size(960, 540),
        const Size(320, 568),
        const Size(568, 320),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final bounds = ending.card.textBounds;
        final reference = ending.card.referenceBounds;
        expect(bounds.left, greaterThanOrEqualTo(0));
        expect(bounds.right, lessThanOrEqualTo(size.width));
        expect(bounds.top, greaterThanOrEqualTo(0));
        expect(bounds.bottom, lessThan(reference.top));
        expect(reference.bottom, lessThan(size.height));
        expect(reference.top - bounds.bottom, lessThanOrEqualTo(24));
        expect(ending.textOpacity, 1); // Resizing never restarts the fade.
        await capturePreview(
          tester,
          game,
          key,
          'genesis-6-5-7-${size.width.toInt()}',
        );
      }
      game.update(30);
      expect(ending.textOpacity, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    },
  );
}
