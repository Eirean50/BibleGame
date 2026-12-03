import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/eden_cutscene.dart';
import 'package:itlective/genesis_judgment_card.dart';
import 'package:itlective/noah_arrival.dart';
import 'package:itlective/noah_transition_timing.dart';

import 'garden_story_test.dart' show capturePreview;

void main() {
  test('Continue prompt uses tap on mobile and click on web', () {
    expect(
      GardenEnding.promptFor(isWeb: false, platform: TargetPlatform.android),
      'Tap anywhere to continue',
    );
    expect(
      GardenEnding.promptFor(isWeb: false, platform: TargetPlatform.iOS),
      'Tap anywhere to continue',
    );
    expect(
      GardenEnding.promptFor(isWeb: true, platform: TargetPlatform.windows),
      'Click anywhere to continue',
    );
  });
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
      var transitions = 0;
      var villageTransitions = 0;
      final ending = GardenEnding(
        onNoahTransition: () => transitions++,
        onVillageTransition: () => villageTransitions++,
      );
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
      await tester.tapAt(const Offset(100, 100));
      expect(transitions, 0);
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
      expect(ending.canContinue, isFalse);
      ending.advance();
      expect(transitions, 0);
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
      game.update(9.8);
      expect(ending.canContinue, isFalse);
      await tester.tapAt(const Offset(100, 100));
      expect(transitions, 0);
      game.update(.2);
      expect(ending.canContinue, isTrue);
      await capturePreview(tester, game, key, 'genesis-continue-ready');
      await tester.tapAt(const Offset(100, 100));
      expect(transitions, 1);
      expect(ending.noah.active, isTrue);
      expect(ending.canContinue, isFalse);
      await tester.tapAt(const Offset(100, 100));
      expect(transitions, 1);
      game.update(NoahTransitionTiming.suspenseFade);
      expect(ending.noah.verseOpacity, 0);
      expect(ending.noah.houseOpacity, 0);
      await capturePreview(tester, game, key, 'genesis-silent-black');
      game.update(4.8);
      expect(ending.noah.verseOpacity, 0);
      game.update(.2 + 2);
      expect(ending.noah.verseOpacity, 1);
      expect(ending.noah.houseOpacity, 0);
      expect(noahFavorText, 'But Noah found favor in the sight of the LORD.');
      await capturePreview(tester, game, key, 'genesis-noah-favor');
      game.update(3);
      expect(ending.noah.houseOpacity, closeTo(.5, .01));
      await capturePreview(tester, game, key, 'genesis-noah-house-fade');
      game.update(2);
      expect(ending.noah.houseOpacity, 1);
      for (final size in [const Size(960, 540), const Size(320, 568)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(ending.noah.houseOpacity, 1);
        await capturePreview(
          tester,
          game,
          key,
          'genesis-noah-house-${size.width.toInt()}',
        );
      }
      expect(ending.textOpacity, 1);
      expect(ending.canEnterVillage, isFalse);
      ending.advance();
      expect(villageTransitions, 0);
      game.update(3);
      expect(ending.canEnterVillage, isFalse);
      expect(ending.noah.familyOpacity, 0);
      game.update(2);
      expect(ending.noah.familyTextOpacity, 1);
      expect(ending.noah.familyOpacity, 0);
      expect(noahFamilyText, contains('Shem, Ham and Japheth.'));
      await capturePreview(tester, game, key, 'genesis-noah-family-text');
      game.update(3);
      expect(ending.noah.familyOpacity, closeTo(.5, .01));
      await capturePreview(tester, game, key, 'genesis-noah-family-fade');
      game.update(2);
      expect(ending.noah.familyOpacity, 1);
      for (final size in [
        const Size(1920, 947),
        const Size(960, 540),
        const Size(320, 568),
        const Size(568, 320),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final panel = ending.noah.familyDialogueBounds;
        final body = ending.noah.familyTextArea;
        expect(panel.left, greaterThanOrEqualTo(0));
        expect(panel.right, lessThanOrEqualTo(size.width));
        expect(panel.bottom, lessThan(size.height - 30));
        expect(panel.contains(body.topLeft), isTrue);
        expect(panel.contains(body.bottomRight), isTrue);
        await capturePreview(
          tester,
          game,
          key,
          'genesis-noah-family-${size.width.toInt()}',
        );
      }
      expect(ending.canEnterVillage, isFalse);
      ending.advance();
      expect(villageTransitions, 0);
      game.update(7);
      expect(ending.canEnterVillage, isTrue);
      ending.advance();
      ending.advance();
      expect(villageTransitions, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    },
  );
}
