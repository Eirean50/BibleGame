import 'dart:async';

import 'package:flame/components.dart';

import 'sword_sound.dart';

/// Scene-owned cues and chase rain. Water/wind/nature loops remain disabled;
/// the game owns the continuous musical score.
class GenesisAudio extends Component {
  GenesisAudio({
    SwordSound? reveal,
    SwordSound? footsteps,
    SwordSound? thunder,
    SwordSound? explosion,
    SwordSound? rain,
  }) : _reveal = reveal ?? SwordSound(asset: revealAsset, volume: 0.55),
       _footsteps =
           footsteps ?? SwordSound(asset: footstepsAsset, volume: 0.32),
       _thunder = thunder ?? SwordSound(asset: thunderAsset, volume: 0.70),
       _explosion =
           explosion ?? SwordSound(asset: explosionAsset, volume: 0.65),
       _rain = rain ?? SwordSound(asset: rainAsset, volume: 0.28, loop: true);

  static const revealAsset = 'audio/genesis_reveal.wav';
  static const footstepsAsset = 'audio/genesis_footsteps.wav';
  static const thunderAsset = 'audio/genesis_thunder.wav';
  static const explosionAsset = 'audio/genesis_explosion.wav';
  static const rainAsset = 'audio/genesis_rain.wav';
  static const assets = [
    revealAsset,
    footstepsAsset,
    thunderAsset,
    explosionAsset,
    rainAsset,
  ];

  final SwordSound _reveal;
  final SwordSound _footsteps;
  final SwordSound _thunder;
  final SwordSound _explosion;
  final SwordSound _rain;
  bool _raining = false;
  bool _rainPlaying = false;
  int _lastThunder = 0;
  int _lastStep = -1;
  bool _suspended = true;
  bool _active = false;
  bool _disposed = false;

  @override
  void onMount() {
    super.onMount();
    _active = true;
    resumeAudio();
  }

  void creationStep(int index) {
    if (_disposed || index == _lastStep) return;
    _lastStep = index;
    // Light, land, heavenly lights, and the formation of mankind.
    if (!_suspended && const [2, 6, 9, 13].contains(index)) {
      unawaited(_reveal.play());
    }
  }

  void pauseAudio() {
    if (_disposed) return;
    _suspended = true;
    unawaited(_reveal.stop());
    unawaited(_footsteps.stop());
    unawaited(_thunder.stop());
    unawaited(_explosion.stop());
    _rainPlaying = false;
    unawaited(_rain.stop());
  }

  /// A single creation chime for a visual miracle in the active scene.
  void revealMoment() {
    if (_active && !_disposed && !_suspended) unawaited(_reveal.play());
  }

  void walkingMoment() {
    if (_active && !_disposed && !_suspended) unawaited(_footsteps.play());
  }

  void thunderMoment() {
    if (_active && !_disposed && !_suspended) unawaited(_thunder.play());
  }

  void explosionMoment() {
    if (_active && !_disposed && !_suspended) unawaited(_explosion.play());
  }

  void stormStep(int thunderCount) {
    if (_disposed) return;
    _raining = true;
    _playRainIfNeeded();
    if (thunderCount > _lastThunder) {
      _lastThunder = thunderCount;
      thunderMoment();
    }
  }

  void _playRainIfNeeded() {
    if (_raining && !_rainPlaying && _active && !_suspended && !_disposed) {
      _rainPlaying = true;
      unawaited(_rain.play());
    }
  }

  void resumeAudio() {
    if (!_active || _disposed || !_suspended) return;
    _suspended = false;
    _playRainIfNeeded();
  }

  void disposeAudio() {
    if (_disposed) return;
    _disposed = true;
    _active = false;
    unawaited(_reveal.dispose());
    unawaited(_footsteps.dispose());
    unawaited(_thunder.dispose());
    unawaited(_explosion.dispose());
    unawaited(_rain.dispose());
  }

  @override
  void onRemove() {
    disposeAudio();
    super.onRemove();
  }
}
