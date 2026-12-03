import 'dart:math' as math;

import 'generate_genesis_sounds.dart' show rate, writeWave;

void main() {
  // Original soft, ascending two-note pixel UI blip; 110 ms, no borrowed audio.
  final samples = List<double>.filled((rate * .11).round(), 0);
  for (var i = 0; i < samples.length; i++) {
    final t = i / rate;
    double tone(double start, double hz, double length) {
      final time = t - start;
      if (time < 0 || time >= length) return 0;
      final envelope = math.sin(math.pi * time / length);
      final phase = 2 * math.pi * hz * time;
      return envelope *
          envelope *
          (math.sin(phase) + .13 * math.sin(phase * 2));
    }

    samples[i] = .38 * tone(0, 740, .045) + .32 * tone(.035, 988, .075);
  }
  writeWave('ui_click', samples);
}
