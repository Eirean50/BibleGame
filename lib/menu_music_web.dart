import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// A plain media element avoids waiting on a suspended Web Audio context.
/// Call play synchronously in the click handler, before awaiting anything, so
/// browser user activation is preserved. Pausing never waits for play/loading.
class MenuMusic {
  static const asset = 'audio/menu_music.wav';
  final web.HTMLAudioElement _audio = web.HTMLAudioElement()
    ..src = Uri.base.resolve('assets/assets/$asset').toString()
    ..preload = 'auto'
    ..loop = true
    ..volume = .38;
  bool _wanted = false;
  bool _disposed = false;

  Future<void> start() {
    if (_disposed) return Future.value();
    _wanted = true;
    if (!_audio.paused) return Future.value();
    // Never queue this behind an earlier autoplay attempt, which may remain
    // pending until interaction. Each gesture must be able to unlock it.
    return _audio.play().toDart.then<void>(
      (_) {
        if (_disposed || !_wanted) _audio.pause();
      },
      onError: (Object error) {
        // A blocked autoplay is retried on the next real user gesture.
      },
    );
  }

  Future<void> stop() {
    _wanted = false;
    _audio.pause();
    return Future.value();
  }

  Future<void> dispose() {
    if (_disposed) return Future.value();
    _disposed = true;
    _wanted = false;
    _audio.pause();
    _audio.removeAttribute('src');
    _audio.load();
    _audio.remove();
    return Future.value();
  }
}
