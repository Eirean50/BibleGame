import 'dart:js_interop';

import 'package:web/web.dart' as web;

class ClickSound {
  final _voices = List.generate(
    3,
    (_) => web.HTMLAudioElement()
      ..src = Uri.base.resolve('assets/assets/audio/ui_click.wav').toString()
      ..preload = 'auto'
      ..volume = .45,
  );
  int _next = 0;
  bool _disposed = false;

  Future<void> play() {
    if (_disposed) return Future.value();
    final voice = _voices[_next++ % _voices.length];
    voice.currentTime = 0;
    // Start inside the gesture; never queue behind music or asset loading.
    return voice.play().toDart.then<void>((_) {}, onError: (Object _) {});
  }

  Future<void> stop() {
    for (final voice in _voices) {
      voice.pause();
    }
    return Future.value();
  }

  Future<void> dispose() {
    _disposed = true;
    for (final voice in _voices) {
      voice.pause();
      voice.removeAttribute('src');
      voice.load();
      voice.remove();
    }
    return Future.value();
  }
}
