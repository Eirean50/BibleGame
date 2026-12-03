import 'dart:math' as math;

import 'generate_genesis_sounds.dart' show rate, writeWave;

// Original 16-bar, 108 BPM title theme. Notes and percussion tails wrap around
// the buffer so the final dominant resolves into the opening chord on repeat.
void main() {
  const beat = 60 / 108;
  final samples = List<double>.filled((64 * beat * rate).round(), 0);
  void note(double start, double beats, int midi, double gain, int voice) {
    final hz = 440 * math.pow(2, (midi - 69) / 12);
    final duration = beats * beat;
    for (var i = 0; i < duration * rate; i++) {
      final t = i / rate;
      final phase = 2 * math.pi * hz * t;
      final envelope =
          math.min(1.0, t / .008) *
          math.min(1.0, (duration - t) / .06) *
          math.exp(-t * (voice == 0 ? 3.2 : 1.8));
      final tone =
          math.sin(phase) +
          (voice == 0 ? .28 : .12) * math.sin(phase * 2) +
          (voice == 0 ? .12 : .04) * math.sin(phase * 3);
      samples[((start * beat * rate).round() + i) % samples.length] +=
          gain * envelope * tone;
    }
  }

  const chords = [
    [48, 52, 55],
    [43, 47, 50],
    [45, 48, 52],
    [41, 45, 48],
    [48, 52, 55],
    [41, 45, 48],
    [50, 53, 57],
    [43, 47, 50],
  ];
  const melody = [
    [72, 76, 79, 76, 74, 72],
    [71, 74, 79, 74, 72, 71],
    [72, 76, 81, 79, 76, 72],
    [69, 72, 77, 76, 72, 69],
    [76, 79, 84, 83, 79, 76],
    [77, 76, 72, 69, 72, 77],
    [74, 77, 81, 79, 77, 74],
    [71, 74, 79, 77, 74, 71],
  ];
  final random = math.Random(17);
  for (var bar = 0; bar < 16; bar++) {
    final chord = chords[bar % 8];
    final start = bar * 4.0;
    for (var step = 0; step < 8; step++) {
      note(start + step * .5, .65, chord[[0, 1, 2, 1][step % 4]] + 12, .043, 0);
    }
    note(start, 1.7, chord[0] - 12, .14, 1);
    note(start + 2, 1.6, chord[0] - 5, .11, 1);
    const onsets = [0.0, .75, 1.5, 2.0, 2.75, 3.5];
    for (var n = 0; n < 6; n++) {
      final pitch = melody[bar % 8][n];
      note(start + onsets[n], .85, pitch, .11, 0);
      note(start + onsets[n] + .375, .8, pitch, .018, 0);
      if (bar >= 8 && n.isEven) {
        note(start + onsets[n], .7, pitch - 12, .025, 1);
      }
    }
    for (var step = 0; step < 8; step++) {
      final onset = ((start + step * .5) * beat * rate).round();
      for (var i = 0; i < rate * .14; i++) {
        final t = i / rate;
        final attack = math.min(1.0, t / .003);
        final noise = random.nextDouble() * 2 - 1;
        final shaker = noise * math.exp(-t * 65) * .026;
        final kick = step % 4 == 0
            ? math.sin(2 * math.pi * (65 * t + 1.6 * (1 - math.exp(-t * 32)))) *
                  math.exp(-t * 30) *
                  .15
            : 0.0;
        final clap = step % 4 == 2 ? noise * math.exp(-t * 40) * .045 : 0.0;
        samples[(onset + i) % samples.length] +=
            attack * (shaker + kick + clap);
      }
    }
  }
  final peak = samples.fold<double>(0, (p, s) => math.max(p, s.abs()));
  for (var i = 0; i < samples.length; i++) {
    samples[i] *= .78 / peak;
  }
  writeWave('menu_music', samples);
}
