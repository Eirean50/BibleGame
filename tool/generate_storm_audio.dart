import 'dart:math' as math;

import 'generate_genesis_sounds.dart' show rate, writeWave;

void main() {
  final music = List<double>.filled(rate * 24, 0);
  void note(
    double start,
    double duration,
    int midi,
    double gain, {
    bool pulse = false,
  }) {
    final hz = 440 * math.pow(2, (midi - 69) / 12);
    for (var i = 0; i < duration * rate; i++) {
      final t = i / rate;
      final envelope = pulse
          ? math.min(1.0, t / 0.015) *
                math.exp(-t * 7) *
                math.min(1.0, (duration - t) / 0.08)
          : math.min(1.0, t / 0.5) * math.min(1.0, (duration - t) / 1.0);
      final phase = math.pi * 2 * hz * t + 0.035 * math.sin(t * 29);
      music[((start * rate).round() + i) % music.length] +=
          gain *
          envelope *
          (math.sin(phase) +
              0.21 * math.sin(phase * 2) +
              0.13 * math.sin(phase * 3.003));
    }
  }

  // Low minor strings, an anxious repeating pulse and sparse descending bells.
  const roots = [38, 34, 31, 33];
  for (var bar = 0; bar < 4; bar++) {
    final start = bar * 6.0;
    final root = roots[bar];
    for (final interval in [0, 7, 15, 26]) {
      note(start, 7, root + interval, interval > 20 ? 0.025 : 0.085);
    }
    for (var beat = 0; beat < 16; beat++) {
      note(start + beat * 0.375, 0.34, root, 0.20, pulse: true);
      note(
        start + beat * 0.375,
        0.28,
        root + [24, 31, 27, 25][beat % 4],
        0.055,
        pulse: true,
      );
    }
    for (var bell = 0; bell < 3; bell++) {
      note(start + bell * 1.5, 1.2, root + 36 - bell * 2, 0.035, pulse: true);
    }
  }
  void closeLoop(List<double> samples) {
    final count = (rate * 0.02).round();
    for (var i = 0; i < count; i++) {
      samples[i] *= i / count;
      samples[samples.length - 1 - i] *= i / count;
    }
  }

  closeLoop(music);
  writeWave('genesis_chase_music', music);
  final random = math.Random(316);
  var soft = 0.0;
  final rain = List<double>.generate(rate * 12, (i) {
    final noise = random.nextDouble() * 2 - 1;
    soft += (noise - soft) * 0.3;
    final swell = 0.9 + 0.1 * math.sin(i / rate * math.pi / 3);
    return (soft * 0.28 + noise * 0.11) * swell;
  });
  closeLoop(rain);
  writeWave('genesis_rain', rain);
}
