import 'package:audioplayers/audioplayers.dart';

class ClickSound {
  final _voices = List.generate(3, (_) => _ClickVoice());
  int _next = 0;
  Future<void> play() => _voices[_next++ % _voices.length].play();
  Future<void> stop() async => Future.wait(_voices.map((v) => v.stop()));
  Future<void> dispose() async => Future.wait(_voices.map((v) => v.dispose()));
}

class _ClickVoice {
  AudioPlayer? _player;
  Future<void>? _prepared;
  bool _disposed = false;
  int _request = 0;

  Future<void> _prepare(AudioPlayer player) async {
    await player.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setVolume(.45);
    await player.setSource(AssetSource('audio/ui_click.wav'));
  }

  Future<void> play() async {
    if (_disposed) return;
    final request = ++_request;
    try {
      final player = _player ??= (AudioPlayer()..positionUpdater = null);
      await (_prepared ??= _prepare(player));
      if (_disposed || request != _request) return;
      await player.seek(Duration.zero);
      if (_disposed || request != _request) return;
      await player.resume();
    } catch (_) {
      // Optional feedback must never fail a button action.
    }
  }

  Future<void> stop() async {
    _request++;
    try {
      await _player?.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _request++;
    // Release immediately, including when asset preparation never completes.
    // Disposing the player closes pending preparation/seek subscriptions.
    try {
      await _player?.dispose();
    } catch (_) {}
  }
}
