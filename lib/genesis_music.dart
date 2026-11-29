import 'dart:async';

import 'sword_sound.dart';

/// Game-owned music: crossfade forward through the story, preserving pause state.
class GenesisMusic {
  GenesisMusic({
    SwordSound? sound,
    SwordSound? serpentSound,
    SwordSound? awakeningSound,
    SwordSound? judgmentSound,
    SwordSound? chaseSound,
  }) : _tracks = [
         sound ?? SwordSound(asset: asset, volume: 0.40, loop: true),
         serpentSound ??
             SwordSound(asset: serpentAsset, volume: 0.40, loop: true),
         awakeningSound ??
             SwordSound(asset: awakeningAsset, volume: 0.48, loop: true),
         judgmentSound ??
             SwordSound(asset: judgmentAsset, volume: 0.58, loop: true),
         chaseSound ?? SwordSound(asset: chaseAsset, volume: 0.50, loop: true),
       ];
  static const asset = 'audio/genesis_music.wav';
  static const serpentAsset = 'audio/genesis_serpent_music.wav';
  static const awakeningAsset = 'audio/genesis_awakening_music.wav';
  static const judgmentAsset = 'audio/genesis_judgment_music.wav';
  static const chaseAsset = 'audio/genesis_chase_music.wav';
  static const fadeDuration = 2.5;
  static const awakeningFadeDuration = 0.8;
  static const judgmentFadeDuration = 0.6;
  static const chaseFadeDuration = 1.2;
  static const _durations = [
    0.0,
    fadeDuration,
    awakeningFadeDuration,
    judgmentFadeDuration,
    chaseFadeDuration,
  ];
  final List<SwordSound> _tracks;
  final _playing = List<bool>.filled(5, false);
  final _gains = [1.0, 0.0, 0.0, 0.0, 0.0];
  List<double> _from = [1.0, 0.0, 0.0, 0.0, 0.0];
  int _target = 0;
  double _blend = 1;
  bool _active = false;
  bool _suspended = false;
  bool _disposed = false;

  void start() {
    if (_disposed) return;
    _active = true;
    _playIfNeeded();
  }

  void _playIfNeeded() {
    if (!_active || _suspended || _disposed) return;
    for (var i = 0; i < _tracks.length; i++) {
      if (!_playing[i] && (_gains[i] > 0 || i == _target)) {
        _playing[i] = true;
        unawaited(_tracks[i].setGain(_gains[i]));
        unawaited(_tracks[i].play());
      }
    }
  }

  void _select(int target) {
    if (_disposed || target <= _target) return;
    _from = List.of(_gains);
    _target = target;
    _blend = 0;
    start();
  }

  void useSerpentTheme() => _select(1);
  void useAwakeningTheme() => _select(2);
  void useJudgmentTheme() => _select(3);
  void useChaseTheme() => _select(4);

  void update(double dt) {
    if (!_active || _suspended || _disposed || _blend >= 1) return;
    final duration = _durations[_target];
    _blend = (_blend + dt.clamp(0.0, duration) / duration).clamp(0.0, 1.0);
    for (var i = 0; i < _tracks.length; i++) {
      _gains[i] = _from[i] * (1 - _blend) + (i == _target ? _blend : 0);
      unawaited(_tracks[i].setGain(_gains[i]));
      if (_blend == 1 && i != _target && _playing[i]) {
        _playing[i] = false;
        unawaited(_tracks[i].stop());
      }
    }
  }

  void pause() {
    if (_disposed) return;
    _suspended = true;
    for (var i = 0; i < _tracks.length; i++) {
      _playing[i] = false;
      unawaited(_tracks[i].stop());
    }
  }

  void resume() {
    if (_disposed) return;
    _suspended = false;
    _playIfNeeded();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _active = false;
    for (final track in _tracks) {
      unawaited(track.dispose());
    }
  }
}
