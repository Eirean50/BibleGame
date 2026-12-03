import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/ui_click_sound.dart';

void main() {
  test(
    'Button actions execute synchronously and disabled callbacks stay disabled',
    () async {
      expect(UiClickSound.wrap(null), isNull);
      var actions = 0;
      final press = UiClickSound.wrap(() => actions++)!;
      for (var i = 0; i < 8; i++) {
        press();
        expect(actions, i + 1); // Never waits for audio loading/playback.
      }
      await UiClickSound.dispose();
    },
  );

  test(
    'Click asset is short, audible PCM with quiet endpoints and no clipping',
    () async {
      final data = await rootBundle.load('assets/audio/ui_click.wav');
      final count = data.getUint32(40, Endian.little) ~/ 2;
      expect(count / data.getUint32(24, Endian.little), closeTo(.11, .001));
      var peak = 0;
      for (var i = 0; i < count; i++) {
        final sample = data.getInt16(44 + i * 2, Endian.little).abs();
        if (sample > peak) peak = sample;
      }
      expect(peak, inExclusiveRange(5000, 32767));
      expect(data.getInt16(44, Endian.little).abs(), lessThan(5));
      expect(
        data.getInt16(44 + (count - 1) * 2, Endian.little).abs(),
        lessThan(5),
      );
    },
  );
}
