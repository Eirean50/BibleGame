import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'garden_story.dart';
import 'genesis_audio.dart';
import 'genesis_judgment_card.dart';
import 'serpent_encounter.dart';
import 'noah_arrival.dart';
import 'noah_transition_timing.dart';

export 'garden_backdrop.dart';

const List<String> edenScript = [
  'By the seventh day, the heavens and the earth were fully completed.',
  'God rested from all the work He had done, blessing the seventh day and making it holy.',
  'The Creator planted a beautiful garden in the east, in Eden.',
  ...gardenStoryScript,
];

class EdenCutscene extends GardenStory {
  EdenCutscene({
    required super.onFinished,
    super.audio,
    super.onSerpentScene,
    super.onAwakening,
    super.onJudgment,
    super.onChase,
  }) : super(storyScript: edenScript, gardenStartIndex: 3, revealGarden: true);

  @override
  bool get canAdvance =>
      (textIndex < 2 ||
          (backdrop.garden.isRevealed &&
              backdrop.garden.isAnimationFinished)) &&
      super.canAdvance;

  @override
  String get waitingHint =>
      textIndex <= 3 ? 'REVEALING THE GARDEN...' : super.waitingHint;
}

/// Hold the clothed couple, fade to black, then reveal Genesis 6:5-7.
class GardenEnding extends PositionComponent with TapCallbacks {
  GardenEnding({
    GenesisAudio? audio,
    this.onNoahTransition,
    this.onVillageTransition,
    bool alreadyFaded = false,
    bool startWithNoah = false,
  }) : audio = audio ?? GenesisAudio(),
       _elapsed = alreadyFaded || startWithNoah
           ? holdDuration + fadeDuration
           : 0 {
    if (startWithNoah) {
      noah.begin();
      noah.elapsed = NoahTransitionTiming.verseStart;
    }
  }

  final GenesisAudio audio;
  final VoidCallback? onNoahTransition;
  final VoidCallback? onVillageTransition;
  bool _villageOpened = false;
  bool get canEnterVillage =>
      onVillageTransition != null &&
      !_villageOpened &&
      noah.elapsed >=
          NoahTransitionTiming.houseStart + NoahTransitionTiming.houseFade + 3;
  final noah = NoahArrival();
  final backdrop = SerpentEncounter(alreadyArrived: true, storyComplete: true);
  final card = GenesisJudgmentCard();
  static const holdDuration = 1.5;
  static const fadeDuration = 4.0;
  static const textFadeDuration = GenesisJudgmentCard.revealDuration;
  static const continueDelay = 10.0;
  static const continueAt =
      holdDuration + fadeDuration + textFadeDuration + continueDelay;
  double _elapsed;
  bool _stormStopped = false;
  double get blackOpacity =>
      ((_elapsed - holdDuration) / fadeDuration).clamp(0.0, 1.0);
  double get textOpacity =>
      ((_elapsed - holdDuration - fadeDuration) / textFadeDuration).clamp(
        0.0,
        1.0,
      );
  bool get scriptureVisible => textOpacity > 0;
  bool get canContinue => _elapsed >= continueAt && !noah.active;
  static String promptFor({
    required bool isWeb,
    required TargetPlatform platform,
  }) =>
      !isWeb &&
          (platform == TargetPlatform.android || platform == TargetPlatform.iOS)
      ? 'Tap anywhere to continue'
      : 'Click anywhere to continue';
  String get continuePrompt =>
      promptFor(isWeb: kIsWeb, platform: defaultTargetPlatform);

  void advance() {
    if (canEnterVillage) {
      _villageOpened = true;
      onVillageTransition?.call();
      return;
    }
    if (!canContinue) return;
    noah.begin();
    onNoahTransition?.call();
  }

  @override
  void onTapUp(TapUpEvent event) => advance();

  @override
  Future<void> onLoad() async => addAll([backdrop, audio, noah]);

  @override
  void updateTree(double dt) {
    super.updateTree(dt);
    _elapsed += math.max(0, dt);
    if (blackOpacity < 1) {
      audio.stormStep(backdrop.flight.storm.thunderCount);
    } else if (!_stormStopped) {
      _stormStopped = true;
      audio.disposeAudio();
    }
  }

  @override
  void renderTree(Canvas canvas) {
    if (noah.active) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = const Color(0xFF000000),
      );
      final remaining = (1 - noah.elapsed / NoahTransitionTiming.suspenseFade)
          .clamp(0.0, 1.0);
      if (remaining > 0) {
        canvas.saveLayer(
          Offset.zero & size.toSize(),
          Paint()..color = Color.fromRGBO(255, 255, 255, remaining),
        );
        card.render(canvas, 1);
        canvas.restore();
      }
      noah.render(canvas);
      if (canEnterVillage) _renderContinuePrompt(canvas);
      return;
    }
    if (blackOpacity < 1) super.renderTree(canvas);
    canvas.drawRect(
      Offset.zero & size.toSize(),
      Paint()..color = Color.fromRGBO(0, 0, 0, blackOpacity),
    );
    card.render(canvas, textOpacity);
    if (canContinue) _renderContinuePrompt(canvas);
  }

  void _renderContinuePrompt(Canvas canvas) {
    final prompt = TextPainter(
      text: TextSpan(
        text: continuePrompt,
        style: const TextStyle(
          fontFamily: 'PixelifySans',
          fontSize: 18,
          color: Color(0xFFE8C681),
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: math.max(1, size.x - 32));
    prompt.paint(
      canvas,
      Offset((size.x - prompt.width) / 2, size.y - prompt.height - 10),
    );
    prompt.dispose();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size.setFrom(size);
    backdrop.size.setFrom(size);
    noah.size.setFrom(size);
    card.size.setFrom(size);
    card.layout();
  }

  @override
  void onRemove() {
    card.dispose();
    super.onRemove();
  }
}
