import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'garden_story.dart';
import 'genesis_audio.dart';
import 'genesis_judgment_card.dart';
import 'serpent_encounter.dart';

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
class GardenEnding extends PositionComponent {
  GardenEnding({GenesisAudio? audio}) : audio = audio ?? GenesisAudio();

  final GenesisAudio audio;
  final backdrop = SerpentEncounter(alreadyArrived: true, storyComplete: true);
  final card = GenesisJudgmentCard();
  static const holdDuration = 1.5;
  static const fadeDuration = 4.0;
  static const textFadeDuration = GenesisJudgmentCard.revealDuration;
  double _elapsed = 0;
  bool _stormStopped = false;
  double get blackOpacity =>
      ((_elapsed - holdDuration) / fadeDuration).clamp(0.0, 1.0);
  double get textOpacity =>
      ((_elapsed - holdDuration - fadeDuration) / textFadeDuration).clamp(
        0.0,
        1.0,
      );
  bool get scriptureVisible => textOpacity > 0;

  @override
  Future<void> onLoad() async => addAll([backdrop, audio]);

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
    if (blackOpacity < 1) super.renderTree(canvas);
    canvas.drawRect(
      Offset.zero & size.toSize(),
      Paint()..color = Color.fromRGBO(0, 0, 0, blackOpacity),
    );
    card.render(canvas, textOpacity);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size.setFrom(size);
    backdrop.size.setFrom(size);
    card.size.setFrom(size);
    card.layout();
  }

  @override
  void onRemove() {
    card.dispose();
    super.onRemove();
  }
}
