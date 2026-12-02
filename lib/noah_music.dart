import 'dart:async';

import 'sword_sound.dart';

/// One choir player shared by Noah's calling and the ark construction.
class NoahMusic {
  NoahMusic({SwordSound? sound})
    : sound = sound ?? SwordSound(asset: asset, volume: .55, loop: true);

  static const asset =
      'images/prepared/Choirs From Heaven (Sound Effect) (1).mp3';
  final SwordSound sound;
  bool _active = false;
  bool _playing = false;
  bool _paused = false;
  bool _disposed = false;

  void start() {
    if (_disposed) return;
    if (!_active) unawaited(sound.setGain(1));
    _active = true;
    _playIfNeeded();
  }

  void setGain(double value) {
    if (!_disposed) unawaited(sound.setGain(value));
  }

  void _playIfNeeded() {
    if (_disposed || !_active || _paused || _playing) return;
    _playing = true;
    unawaited(sound.play());
  }

  void _stopPlaying() {
    if (!_playing) return;
    _playing = false;
    unawaited(sound.stop());
  }

  void stop() {
    _active = false;
    _stopPlaying();
  }

  void pause() {
    _paused = true;
    _stopPlaying();
  }

  void resume() {
    _paused = false;
    _playIfNeeded();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _active = false;
    _playing = false;
    unawaited(sound.dispose());
  }
}
