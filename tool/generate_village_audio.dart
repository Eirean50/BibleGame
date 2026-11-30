import 'dart:math' as math;

import 'generate_genesis_sounds.dart' show rate, writeWave;

// Original stylized effects: crackling fire, overlapping vowel screams, metal
// clashes and low impacts. No recorded voices or external samples.
void main() {
  final random = math.Random(611);
  final samples = List<double>.filled(rate * 20, 0);
  const tau = math.pi * 2;
  var rumble = 0.0;
  var crackle = 0.0;
  for (var i = 0; i < samples.length; i++) {
    final noise = random.nextDouble() * 2 - 1;
    rumble += .018 * (noise - rumble);
    if (random.nextDouble() < .0008) crackle = .1 + random.nextDouble() * .22;
    crackle *= .992;
    samples[i] = rumble * 1.2 + noise * (.045 + crackle);
  }
  void add(double start, double duration, double Function(double) signal) {
    for (var i = 0; i < duration * rate; i++) {
      final t = i / rate;
      final envelope =
          math.min(1.0, t / .015) * math.min(1.0, (duration - t) / .06);
      samples[((start * rate).round() + i) % samples.length] +=
          signal(t) * envelope;
    }
  }

  for (var cry = 0; cry < 17; cry++) {
    final start = .4 + cry * 1.12 + random.nextDouble() * .55;
    final duration = .8 + random.nextDouble() * 1.3;
    final base = [185.0, 290.0, 370.0, 235.0][cry % 4];
    var phase = 0.0;
    add(start, duration, (t) {
      final progress = t / duration;
      final pitch =
          base * (1 + .25 * math.sin(math.pi * progress) - .15 * progress) +
          10 * math.sin(tau * 6 * t);
      phase += tau * pitch / rate;
      var voice = 0.0;
      for (var h = 1; h <= 12; h++) {
        final hz = h * pitch;
        final formant =
            .2 * math.exp(-math.pow((hz - 800) / 260, 2)) +
            .16 * math.exp(-math.pow((hz - 1250) / 350, 2)) +
            .04 * math.exp(-math.pow((hz - 2700) / 450, 2));
        voice += math.sin(phase * h) * formant;
      }
      return (voice * .65 + (random.nextDouble() * 2 - 1) * .025) *
          math.pow(math.sin(math.pi * progress), .65);
    });
  }
  for (var hit = 0; hit < 34; hit++) {
    final start = hit * .59 + random.nextDouble() * .3;
    final pitch = 650 + random.nextDouble() * 500;
    add(
      start,
      .65,
      (t) =>
          .12 *
              math.exp(-t * 9) *
              (math.sin(tau * pitch * t) +
                  .55 * math.sin(tau * pitch * 1.47 * t) +
                  .3 * math.sin(tau * pitch * 2.13 * t)) +
          .17 * math.exp(-t * 22) * (random.nextDouble() * 2 - 1) +
          .18 * math.exp(-t * 16) * math.sin(tau * 95 * t),
    );
  }
  final peak = samples.fold<double>(0, (a, b) => math.max(a, b.abs()));
  for (var i = 0; i < samples.length; i++) {
    final edge = math.min(
      1.0,
      math.min(i, samples.length - 1 - i) / (rate * .025),
    );
    samples[i] *= .85 / math.max(1, peak) * edge;
  }
  writeWave('genesis_village', samples);
}
