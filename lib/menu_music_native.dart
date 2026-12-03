import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Menu-owned loop. Serializes commands so leaving during preparation cannot
/// start music over the story. A blocked web autoplay can retry on interaction.
class MenuMusic {
  static const asset = 'audio/menu_music.wav';
  AudioPlayer? _player;
  bool _prepared = false;
  bool _wanted = false;
  bool _playing = false;
  bool _disposed = false;
  Future<void> _pending = Future.value();

  Future<void> start() {
    if (_disposed) return Future.value();
    _wanted = true;
    return _sync();
  }

  Future<void> stop() {
    _wanted = false;
    return _sync();
  }

  Future<void> _sync() => _pending = _pending.then((_) async {
    if (_disposed) return;
    try {
      if (!_wanted) {
        await _player?.pause();
        _playing = false;
        return;
      }
      if (_playing) return;
      final player = _player ??= (AudioPlayer()..positionUpdater = null);
      if (!_prepared) {
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(.38);
        await player.setSource(AssetSource(asset));
        _prepared = true;
      }
      if (_disposed || !_wanted) return;
      await player.resume();
      _playing = true;
    } catch (error) {
      _playing = false;
      debugPrint('Menu music unavailable: $error');
    }
  });

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _wanted = false;
    await _pending;
    try {
      await _player?.dispose();
    } catch (error) {
      debugPrint('Could not dispose menu music: $error');
    }
  }
}
