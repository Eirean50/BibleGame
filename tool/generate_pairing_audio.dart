import 'dart:math' as math;

import 'generate_genesis_sounds.dart' show rate, writeWave;

void main() {
  var phase = 0.0;
  const duration = .22;
  final samples = List<double>.generate((rate * duration).round(), (i) {
    final t = i / rate;
    phase += 2 * math.pi * (190 - 90 * t / duration) / rate;
    final envelope = math.sin(math.pi * t / duration);
    return (math.sin(phase) + .3 * math.sin(phase * 3)) * envelope * .38;
  });
  writeWave('gathering_wrong_pair', samples);
}
