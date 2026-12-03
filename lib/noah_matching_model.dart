import 'dart:math';

import 'animal_species.dart';

enum NoahMatchPhase {
  entering,
  pointing,
  choosing,
  matched,
  departing,
  complete,
}

enum NoahCardResult { ignored, wrong, correct }

class NoahAnimalCard {
  const NoahAnimalCard(this.species, this.sex);
  final GatheringSpecies species;
  final int sex;
}

/// Six shuffled rounds. Every choice set contains exactly one valid partner.
class NoahMatchingModel {
  NoahMatchingModel({Random? random}) : _random = random ?? Random() {
    _order = List.of(GatheringSpecies.values)..shuffle(_random);
    _prepareRound();
  }
  final Random _random;
  late final List<GatheringSpecies> _order;
  late NoahAnimalCard animal;
  List<NoahAnimalCard> cards = [];
  NoahMatchPhase phase = NoahMatchPhase.entering;
  double phaseTime = 0, elapsed = 0, wrongTime = 0;
  int matchedCount = 0, wrongIndex = -1, selectedIndex = -1;
  final rejected = <int>{};
  static const roundCount = 6;
  static const entranceDuration = 2.6, pointingDuration = .65;
  static const matchedDuration = 2.6, departureDuration = 3.2;
  NoahAnimalCard get partner => cards[correctIndex];
  bool get partnerVisible =>
      phase == NoahMatchPhase.matched || phase == NoahMatchPhase.departing;
  double get partnerArrivalProgress => phase == NoahMatchPhase.matched
      ? (phaseTime / matchedDuration).clamp(0.0, 1.0)
      : phase == NoahMatchPhase.departing
      ? 1
      : 0;
  bool get complete => phase == NoahMatchPhase.complete;
  bool get pointsRight =>
      phase == NoahMatchPhase.matched ||
      phase == NoahMatchPhase.departing ||
      complete;
  bool get cardsVisible =>
      phase == NoahMatchPhase.choosing || phase == NoahMatchPhase.matched;
  bool get canChoose =>
      phase == NoahMatchPhase.choosing && phaseTime >= .8 && wrongTime <= 0;
  int get correctIndex => cards.indexWhere(
    (c) => c.species == animal.species && c.sex != animal.sex,
  );
  String get message => complete
      ? 'All animals matched!'
      : pointsRight
      ? 'Animal matched!'
      : wrongTime > 0
      ? 'Try again! Find the matching animal.'
      : phase == NoahMatchPhase.entering
      ? 'An animal is coming to Noah...'
      : 'Choose the matching animal.';

  void _prepareRound() {
    animal = NoahAnimalCard(_order[matchedCount], _random.nextInt(2));
    final others =
        GatheringSpecies.values.where((s) => s != animal.species).toList()
          ..shuffle(_random);
    cards = [
      NoahAnimalCard(animal.species, 1 - animal.sex),
      for (final s in others.take(2)) NoahAnimalCard(s, _random.nextInt(2)),
    ]..shuffle(_random);
    rejected.clear();
    wrongIndex = selectedIndex = -1;
    wrongTime = 0;
    _enter(NoahMatchPhase.entering);
  }

  void _enter(NoahMatchPhase next) {
    phase = next;
    phaseTime = 0;
  }

  NoahCardResult choose(int index) {
    if (!canChoose ||
        index < 0 ||
        index >= cards.length ||
        rejected.contains(index)) {
      return NoahCardResult.ignored;
    }
    if (index != correctIndex) {
      wrongIndex = index;
      wrongTime = .85;
      rejected.add(index);
      return NoahCardResult.wrong;
    }
    selectedIndex = index;
    matchedCount++;
    _enter(NoahMatchPhase.matched);
    return NoahCardResult.correct;
  }

  void update(double dt) {
    if (dt <= 0 || !dt.isFinite || complete) return;
    var remaining = min(dt, .25);
    while (remaining > .000001) {
      final step = min(.025, remaining);
      elapsed += step;
      phaseTime += step;
      wrongTime = max(0, wrongTime - step);
      switch (phase) {
        case NoahMatchPhase.entering:
          if (phaseTime >= entranceDuration) _enter(NoahMatchPhase.pointing);
        case NoahMatchPhase.pointing:
          if (phaseTime >= pointingDuration) _enter(NoahMatchPhase.choosing);
        case NoahMatchPhase.matched:
          if (phaseTime >= matchedDuration) _enter(NoahMatchPhase.departing);
        case NoahMatchPhase.departing:
          if (phaseTime >= departureDuration) {
            if (matchedCount == roundCount) {
              _enter(NoahMatchPhase.complete);
            } else {
              _prepareRound();
            }
          }
        case NoahMatchPhase.choosing:
        case NoahMatchPhase.complete:
          break;
      }
      remaining -= step;
    }
  }
}
