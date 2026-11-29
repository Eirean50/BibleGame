// Original dramatic score and a separate thunder strike for Genesis 3:14.
import 'dart:math' as math;

import 'generate_genesis_sounds.dart' show rate, writeWave;

void main() {
  const duration = 16.0;
  final music = List<double>.filled((rate * duration).round(), 0);
  void tone(
    double start,
    double length,
    int midi,
    double gain, {
    bool brass = false,
  }) {
    final hz = 440 * math.pow(2, (midi - 69) / 12);
    for (var i = 0; i < (length * rate).round(); i++) {
      final t = i / rate;
      final phase = 2 * math.pi * hz * t;
      final envelope =
          math.min(1.0, t / 0.015) *
          math.min(1.0, (length - t) / 0.10) *
          (brass ? 1 : math.exp(-t * 5));
      final wave =
          math.sin(phase) +
          0.35 * math.sin(phase * 2) +
          0.20 * math.sin(phase * 3) +
          0.08 * math.sin(phase * 5);
      music[((start * rate).round() + i) % music.length] +=
          wave * gain * envelope;
    }
  }

  const roots = [38, 34, 31, 33];
  for (var bar = 0; bar < 8; bar++) {
    final root = roots[bar % roots.length];
    for (final pitch in [root, root + 7, root + 15]) {
      tone(bar * 2, 1.65, pitch, 0.10, brass: true);
    }
    for (var step = 0; step < 8; step++) {
      tone(
        bar * 2 + step * 0.25,
        0.22,
        root + [24, 31, 27, 36][step % 4],
        0.10,
      );
    }
    for (var beat = 0; beat < 4; beat++) {
      final start = ((bar * 2 + beat * 0.5) * rate).round();
      for (var i = 0; i < rate * 0.4; i++) {
        final t = i / rate;
        music[(start + i) % music.length] +=
            math.sin(2 * math.pi * (48 * t + 3 * (1 - math.exp(-t * 22)))) *
            math.exp(-t * 10) *
            math.min(1.0, t / 0.004) *
            0.5;
      }
    }
  }
  // Silence the boundary gently to avoid a click when looping.
  for (var i = 0; i < rate * 0.025; i++) {
    final gain = i / (rate * 0.025);
    music[i] *= gain;
    music[music.length - 1 - i] *= gain;
  }
  writeWave('genesis_judgment_music', music);

  final random = math.Random(314);
  var low = 0.0;
  var mid = 0.0;
  final thunder = List<double>.generate(rate * 5, (i) {
    final t = i / rate;
    final noise = random.nextDouble() * 2 - 1;
    low += (noise - low) * 0.018;
    mid += (noise - mid) * 0.20;
    final crack = mid * math.exp(-t * 9) * 1.8;
    final rumble = low * (1 + 0.3 * math.sin(t * 17)) * math.exp(-t * 0.7) * 4;
    return (crack + rumble) *
        math.min(1.0, t / 0.003) *
        math.min(1.0, (5 - t) / 0.5);
  });
  writeWave('genesis_thunder', thunder);
}
