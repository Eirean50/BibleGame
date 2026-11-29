import 'dart:math' as math;

import 'generate_genesis_sounds.dart' show rate, writeWave;

void main() {
  final random = math.Random(315);
  var low = 0.0;
  final samples = List<double>.generate(rate * 3, (i) {
    final t = i / rate;
    final noise = random.nextDouble() * 2 - 1;
    low += (noise - low) * 0.09;
    final crack = noise * 0.4 * math.exp(-t * 18);
    final debris = low * 1.8 * math.exp(-t * 2.8);
    final boom =
        math.sin(2 * math.pi * (38 * t + 3 * (1 - math.exp(-t * 14)))) *
        math.exp(-t * 3.1) *
        0.65;
    return (crack + debris + boom) *
        math.min(1.0, t / 0.002) *
        math.min(1.0, (3 - t) / 0.3);
  });
  writeWave('genesis_explosion', samples);
}
