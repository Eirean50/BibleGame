import 'dart:math' as math;

import 'generate_genesis_sounds.dart' show rate, writeWave;

void main() {
  // Original gentle major-key cue: soft sustained harmony and ascending bells.
  final samples = List<double>.filled(rate * 32, 0);
  void note(double start, double length, int midi, double gain, bool bell) {
    final hz = 440 * math.pow(2, (midi - 69) / 12);
    for (var i = 0; i < length * rate; i++) {
      final t = i / rate;
      final attack = math.min(1.0, t / (bell ? .025 : .8));
      final release = math.min(1.0, (length - t) / .8);
      final decay = bell ? math.exp(-t * 1.1) : .8;
      final phase = 2 * math.pi * hz * t;
      final tone =
          math.sin(phase) +
          .12 * math.sin(phase * 2) +
          (bell ? .06 * math.sin(phase * 3) : 0);
      samples[((start * rate).round() + i) % samples.length] +=
          gain * attack * release * decay * tone;
    }
  }

  const chords = [
    [48, 52, 55, 62],
    [45, 52, 57, 60],
    [41, 48, 53, 57],
    [43, 50, 55, 59],
  ];
  for (var bar = 0; bar < 4; bar++) {
    final chord = chords[bar];
    for (final midi in chord) {
      note(bar * 8.0, 9, midi, .065, false);
    }
    for (var beat = 0; beat < 8; beat++) {
      note(bar * 8.0 + beat, 3, chord[beat % 4] + 24, .09, true);
    }
  }
  for (var i = 0; i < rate * .03; i++) {
    final gain = i / (rate * .03);
    samples[i] *= gain;
    samples[samples.length - 1 - i] *= gain;
  }
  writeWave('genesis_noah_music', samples);
}
