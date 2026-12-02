import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/genesis_music.dart';
import 'package:itlective/sword_sound.dart';

class _Sound extends SwordSound {
  int plays = 0;
  int stops = 0;
  int disposals = 0;
  double gain = 1;
  @override
  Future<void> setGain(double value) async => gain = value;
  @override
  Future<void> play() async => plays++;
  @override
  Future<void> stop() async => stops++;
  @override
  Future<void> dispose() async => disposals++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Noah chapter shortcut fades directly into hope without earlier music',
    () {
      final opening = _Sound();
      final hope = _Sound();
      final music = GenesisMusic(
        sound: opening,
        serpentSound: _Sound(),
        awakeningSound: _Sound(),
        judgmentSound: _Sound(),
        chaseSound: _Sound(),
        hopefulSound: hope,
      );
      music.beginNoahTransition(skipSilence: true);
      music.update(1);
      expect(opening.plays, 0);
      expect(hope.plays, 1);
      expect(hope.gain, .5);
      music.update(1);
      expect(hope.gain, 1);
      music.dispose();
    },
  );

  test('Village fades hope to silence and resume does not restart it', () {
    final hope = _Sound();
    final music = GenesisMusic(
      sound: _Sound(),
      serpentSound: _Sound(),
      awakeningSound: _Sound(),
      judgmentSound: _Sound(),
      chaseSound: _Sound(),
      hopefulSound: hope,
    );
    music.beginNoahTransition();
    music.update(15);
    expect(hope.gain, 1);
    music.fadeOut();
    music.update(1);
    expect(hope.gain, .5);
    music.fadeOut();
    music.pause();
    music.update(100);
    expect(hope.gain, .5);
    music.resume();
    music.update(1);
    expect(hope.gain, 0);
    final plays = hope.plays;
    music.pause();
    music.resume();
    music.update(100);
    expect(hope.plays, plays);
    music.dispose();
  });

  test('Noah transition fades suspense, stays silent five seconds, then brings hope', () {
    final chase = _Sound();
    final hope = _Sound();
    final music = GenesisMusic(
      sound: _Sound(),
      serpentSound: _Sound(),
      awakeningSound: _Sound(),
      judgmentSound: _Sound(),
      chaseSound: chase,
      hopefulSound: hope,
    );
    music.useChaseTheme();
    music.update(2);
    expect(chase.gain, 1);
    music.beginNoahTransition();
    music.update(1.5);
    expect(chase.gain, closeTo(.5, .001));
    music.beginNoahTransition(); // Repeated clicks cannot restart the fade.
    music.update(1.5);
    expect(chase.gain, 0);
    expect(chase.stops, 1);
    expect(hope.plays, 0);
    final chasePlays = chase.plays;
    music.pause();
    music.update(100);
    music.resume();
    expect(chase.plays, chasePlays);
    music.update(4.99);
    expect(hope.plays, 0);
    music.update(.02);
    expect(hope.plays, 1);
    expect(hope.gain, greaterThan(0));
    expect(hope.gain, lessThan(.02));
    music.update(2);
    expect(hope.gain, 1);
    music.pause();
    music.resume();
    expect(chase.plays, chasePlays);
    expect(hope.plays, 2);
    music.useChaseTheme();
    music.update(100);
    expect(chase.plays, chasePlays);
    music.dispose();
    expect(hope.disposals, 1);
  });

  test(
    'Chase suspense fades from judgment and resumes without earlier tracks',
    () {
      final judgment = _Sound();
      final chase = _Sound();
      final music = GenesisMusic(
        sound: _Sound(),
        serpentSound: _Sound(),
        awakeningSound: _Sound(),
        judgmentSound: judgment,
        chaseSound: chase,
      );
      music.useJudgmentTheme();
      music.update(0.6);
      music.useChaseTheme();
      music.useChaseTheme();
      music.update(0.6);
      expect(judgment.gain, closeTo(0.5, 0.001));
      expect(chase.gain, closeTo(0.5, 0.001));
      expect(chase.plays, 1);
      music.pause();
      music.update(30);
      music.resume();
      music.update(0.6);
      expect(chase.gain, 1);
      expect(judgment.gain, 0);
      music.pause();
      music.resume();
      music.useJudgmentTheme();
      expect(judgment.plays, 2);
      expect(chase.plays, 3);
      music.dispose();
      expect(chase.disposals, 1);
    },
  );

  test('Judgment replaces awakening once and survives pause and ending', () {
    final peaceful = _Sound();
    final serpent = _Sound();
    final awakening = _Sound();
    final judgment = _Sound();
    final music = GenesisMusic(
      sound: peaceful,
      serpentSound: serpent,
      awakeningSound: awakening,
      judgmentSound: judgment,
    );
    music.start();
    music.useAwakeningTheme();
    music.update(0.8);
    music.useJudgmentTheme();
    music.useJudgmentTheme();
    expect(judgment.plays, 1);
    music.update(0.3);
    expect(awakening.gain, closeTo(0.5, 0.001));
    expect(judgment.gain, closeTo(0.5, 0.001));
    music.pause();
    music.update(10);
    expect(judgment.gain, closeTo(0.5, 0.001));
    music.resume();
    music.update(0.3);
    expect(awakening.gain, 0);
    expect(judgment.gain, 1);
    music.start();
    music.pause();
    music.resume();
    expect(awakening.plays, 2);
    expect(judgment.plays, 3);
    music.dispose();
    music.dispose();
    expect(judgment.disposals, 1);
  });

  test(
    'Awakening crossfades once and remains selected after pause and ending',
    () {
      final peaceful = _Sound();
      final serpent = _Sound();
      final awakening = _Sound();
      final music = GenesisMusic(
        sound: peaceful,
        serpentSound: serpent,
        awakeningSound: awakening,
      );
      music.start();
      music.useSerpentTheme();
      music.update(2.5);
      expect(awakening.plays, 0);
      music.useAwakeningTheme();
      music.useAwakeningTheme();
      expect(awakening.plays, 1);
      music.update(0.4);
      expect(serpent.gain, closeTo(0.5, 0.001));
      expect(awakening.gain, closeTo(0.5, 0.001));
      music.pause();
      music.update(10);
      expect(awakening.gain, closeTo(0.5, 0.001));
      music.resume();
      music.update(0.4);
      expect(serpent.gain, 0);
      expect(awakening.gain, 1);
      music.start();
      music.useSerpentTheme();
      music.pause();
      music.resume();
      expect(peaceful.plays, 1);
      expect(serpent.plays, 2);
      expect(awakening.plays, 3);
      music.dispose();
      music.dispose();
      expect(awakening.disposals, 1);
    },
  );

  test('Serpent music fades in once and survives pause and final route', () {
    final peaceful = _Sound();
    final serpent = _Sound();
    final music = GenesisMusic(sound: peaceful, serpentSound: serpent);
    music.start();
    expect(serpent.plays, 0);
    music.useSerpentTheme();
    music.useSerpentTheme();
    expect(serpent.plays, 1);
    expect(serpent.gain, 0);
    music.update(1.25);
    expect(peaceful.gain, closeTo(0.5, 0.001));
    expect(serpent.gain, closeTo(0.5, 0.001));
    music.pause();
    music.update(10);
    expect(serpent.gain, closeTo(0.5, 0.001));
    music.resume();
    music.update(1.25);
    expect(peaceful.gain, 0);
    expect(peaceful.stops, 2);
    expect(serpent.gain, 1);
    music.start(); // The final field route retains the selected music.
    expect(serpent.plays, 2);
    music.pause();
    music.resume();
    expect(peaceful.plays, 2);
    expect(serpent.plays, 3);
    music.dispose();
    music.dispose();
    expect(peaceful.disposals, 1);
    expect(serpent.disposals, 1);
    music.start();
    music.useSerpentTheme();
    expect(serpent.plays, 3);
  });

  test(
    'Music stays silent before Genesis and does not restart between scenes',
    () {
      final sound = _Sound();
      final music = GenesisMusic(sound: sound);
      music.resume();
      expect(sound.plays, 0);
      music.start();
      music.start();
      music.start();
      expect(sound.plays, 1);
      music.pause();
      expect(sound.stops, 1);
      // A route finishing loading in the background stays silent.
      music.start();
      expect(sound.plays, 1);
      music.resume();
      music.resume();
      expect(sound.plays, 2);
      music.dispose();
      music.dispose();
      music.start();
      music.resume();
      expect(sound.disposals, 1);
      expect(sound.plays, 2);
    },
  );

  for (final track in {
    GenesisMusic.asset: 32.0,
    GenesisMusic.serpentAsset: 31.7,
    GenesisMusic.awakeningAsset: 23.7,
    GenesisMusic.judgmentAsset: 16.0,
    GenesisMusic.chaseAsset: 24.0,
    GenesisMusic.hopefulAsset: 32.0,
    'audio/genesis_village.wav': 20.0,
  }.entries) {
    test('${track.key} is audible without clipping or a seam click', () async {
      final data = await rootBundle.load('assets/${track.key}');
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      expect(String.fromCharCodes(bytes.take(4)), 'RIFF');
      final rate = data.getUint32(24, Endian.little);
      expect(rate, 44100);
      expect(data.getUint32(40, Endian.little), data.lengthInBytes - 44);
      final count = (data.lengthInBytes - 44) ~/ 2;
      expect(count / rate, track.value);
      var peak = 0;
      var energy = 0.0;
      for (var i = 44; i < data.lengthInBytes; i += 2) {
        final sample = data.getInt16(i, Endian.little);
        if (sample.abs() > peak) peak = sample.abs();
        energy += (sample / 32768) * (sample / 32768);
      }
      expect(peak, inExclusiveRange(1000, 32767));
      expect(energy / count, greaterThan(0.0001));
      final first = data.getInt16(44, Endian.little);
      final last = data.getInt16(data.lengthInBytes - 2, Endian.little);
      expect((first - last).abs(), lessThan(1000));
    });
  }
}
