import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// One reusable player per fighter, using a sword swish without a voice.
class SwordSound {
  SwordSound({
    this.asset = 'audio/sword_slash.wav',
    this.volume = 0.75,
    this.loop = false,
    this.mixWithOthers = false,
  });

  final String asset;
  final double volume;
  final bool loop;
  final bool mixWithOthers;
  AudioPlayer? _player;
  Future<void>? _preparation;
  bool _disposed = false;
  int _request = 0;
  double _gain = 1;

  Future<void> _prepare(AudioPlayer player) async {
    if (mixWithOthers) {
      await player.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
    }
    await player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
    await player.setVolume(volume * _gain);
    await player.setSource(AssetSource(asset));
  }

  Future<void> play() async {
    if (_disposed) return;
    final request = ++_request;
    try {
      // Effects have no progress UI, so they need no per-frame position polls.
      final player = _player ??= (AudioPlayer()..positionUpdater = null);
      await (_preparation ??= _prepare(player));
      if (_disposed || request != _request) return;
      await player.seek(Duration.zero);
      if (_disposed || request != _request) return;
      await player.resume();
    } catch (error) {
      debugPrint('Sword sound unavailable: $error');
    }
  }

  Future<void> stop() async {
    final request = ++_request;
    try {
      await _preparation;
      if (!_disposed && request == _request) await _player?.stop();
    } catch (error) {
      debugPrint('Could not stop sword sound: $error');
    }
  }

  /// Relative level for soundtrack fades; safe before the player is prepared.
  Future<void> setGain(double gain) async {
    _gain = gain.clamp(0.0, 1.0);
    if (_disposed || _player == null) return;
    try {
      await _preparation;
      if (!_disposed) await _player?.setVolume(volume * _gain);
    } catch (error) {
      debugPrint('Could not adjust sound volume: $error');
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _request++;
    try {
      await _preparation;
    } catch (_) {
      // A failed preparation still owns a native player that needs disposal.
    }
    try {
      await _player?.dispose();
    } catch (error) {
      debugPrint('Could not dispose sword sound: $error');
    }
  }
}
