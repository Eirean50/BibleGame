import 'dart:async';

import 'ui_click_sound_native.dart'
    if (dart.library.js_interop) 'ui_click_sound_web.dart';

/// Shared, non-blocking feedback for enabled controls, including keyboard
/// activation. It never participates in navigation or gameplay completion.
class UiClickSound {
  static ClickSound? _sound;
  static void play() => unawaited((_sound ??= ClickSound()).play());

  static void Function()? wrap(void Function()? action) => action == null
      ? null
      : () {
          play();
          action();
        };

  static Future<void> stop() async => _sound?.stop();

  static Future<void> dispose() async {
    final sound = _sound;
    _sound = null;
    await sound?.dispose();
  }
}
