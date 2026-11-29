import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/garden_flight.dart';
import 'package:itlective/garden_storm.dart';
import 'package:itlective/eden_exile.dart';

void main() {
  test(
    'Lightning precedes thunder and persists across verses and clothing',
    () {
      final flight = GardenFlight()..showScene(26);
      flight.update(GardenStorm.firstLightning);
      expect(flight.storm.flash, 1);
      expect(flight.storm.thunderCount, 0);
      flight.update(0.36);
      expect(flight.storm.thunderCount, 1);
      flight.showScene(27);
      flight.update(GardenStorm.interval);
      expect(flight.storm.thunderCount, 2);
      flight.showScene(GardenFlight.clothingScene);
      flight.update(3);
      final distance = flight.travelTime;
      final weather = flight.storm.elapsed;
      flight.update(8);
      expect(flight.travelTime, distance);
      expect(flight.storm.elapsed, weather + 8);
      expect(flight.fullyClothed, isTrue);
      final before = flight.storm.elapsed;
      flight.update(-1);
      expect(flight.storm.elapsed, before);
    },
  );
  test(
    'The cave barrier rises only after both leave, then the angel descends',
    () {
      final flight = GardenFlight()..showScene(GardenFlight.exileScene);
      flight.update(30);
      expect(flight.exile.started, isFalse);
      expect(flight.canLeaveScene, isFalse);
      flight.exile.begin();
      flight.update(EdenExile.crossingDuration - .01);
      expect(flight.exile.coupleCleared, isFalse);
      expect(flight.exile.entranceSealed, isFalse);
      expect(flight.exile.barrierRise, 0);
      expect(flight.exile.angelVisible, isFalse);
      flight.update(.02);
      expect(flight.exile.coupleCleared, isTrue);
      expect(flight.isRunning, isFalse);
      final distance = flight.travelTime;
      flight.update(1);
      final partialRise = flight.exile.barrierRise;
      expect(partialRise, inExclusiveRange(0, 1));
      expect(flight.exile.angelVisible, isFalse);
      flight.exile
          .begin(); // A repeated narration update cannot reset the shot.
      flight.update(1.4);
      expect(flight.travelTime, distance);
      expect(flight.exile.entranceSealed, isTrue);
      expect(flight.exile.barrierRise, 1);
      expect(flight.exile.barrierRise, greaterThan(partialRise));
      expect(flight.exile.angelArrived, isFalse);
      expect(flight.canLeaveScene, isFalse);
      flight.update(4);
      expect(flight.canLeaveScene, isTrue);
      expect(flight.isSad, isTrue);
      expect(flight.fullyClothed, isFalse);
      flight.showScene(GardenFlight.clothingScene);
      flight.update(GardenFlight.clothingDuration);
      expect(flight.fullyClothed, isTrue);
      expect(flight.exile.entranceSealed, isTrue);
      expect(flight.isSad, isTrue);
    },
  );

  test('Large updates and the final tableau retain the completed exile', () {
    final flight = GardenFlight()..showScene(GardenFlight.exileScene);
    flight.exile.begin();
    flight.update(100);
    expect(flight.travelTime, EdenExile.crossingDuration);
    expect(flight.canLeaveScene, isTrue);
    final ending = GardenFlight(completed: true);
    expect(ending.exile.complete, isTrue);
    expect(ending.isSad, isTrue);
    expect(ending.fullyClothed, isTrue);
    expect(ending.lionVisible, isFalse);
  });
}
