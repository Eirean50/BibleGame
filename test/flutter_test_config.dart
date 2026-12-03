import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itlective/village_scene.dart';
import 'package:itlective/noah_calling.dart';
import 'package:itlective/ui_click_sound.dart';

// Story/gameplay now starts ambient audio on entry. Widget tests have no native
// audio host, so emulate preparation and seeking while using the real assets.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final font = FontLoader('PixelifySans')
    ..addFont(rootBundle.load('assets/fonts/PixelifySans.ttf'));
  await font.load();
  setUp(() async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final channels = <MethodChannel>[];
    void mock(String name, Future<Object?> Function(MethodCall) handler) {
      final channel = MethodChannel(name);
      channels.add(channel);
      messenger.setMockMethodCallHandler(channel, handler);
    }

    void event(String id, String name) {
      messenger.handlePlatformMessage(
        'xyz.luan/audioplayers/events/$id',
        const StandardMethodCodec().encodeSuccessEnvelope({
          'event': name,
          'value': true,
        }),
        (_) {},
      );
    }

    mock('xyz.luan/audioplayers.global', (_) async => null);
    mock('xyz.luan/audioplayers.global/events', (_) async => null);
    mock('xyz.luan/audioplayers', (call) async {
      final id = (call.arguments as Map)['playerId'] as String;
      switch (call.method) {
        case 'create':
          mock('xyz.luan/audioplayers/events/$id', (_) async => null);
        case 'setSourceUrl':
          event(id, 'audio.onPrepared');
        case 'seek':
          event(id, 'audio.onSeekComplete');
        case 'getDuration':
          return 24000;
        case 'getCurrentPosition':
          return 0;
      }
      return null;
    });
    // Initialize platform streams outside the widget test's fake async zone.
    await AudioPlayer.global.ensureInitialized();
    final previous = AudioCache.instance;
    AudioCache.instance = AudioCache();
    for (final name in [
      'ui_click.wav',
      'menu_music.wav',
      'sword_attack.wav',
      'gathering_wrong_pair.wav',
      'sword_slash.wav',
      'warnew_battle.m4a',
      "Tim Curry's devil laugh (legend).mp3",
      'genesis_waters.wav',
      'genesis_wind.wav',
      'genesis_nature.wav',
      'genesis_reveal.wav',
      'genesis_footsteps.wav',
      'genesis_music.wav',
      'genesis_serpent_music.wav',
      'genesis_awakening_music.wav',
      'genesis_judgment_music.wav',
      'genesis_chase_music.wav',
      'genesis_noah_music.wav',
      'genesis_village.wav',
      'genesis_thunder.wav',
      'genesis_explosion.wav',
      'genesis_rain.wav',
    ]) {
      AudioCache.instance.loadedFiles['audio/$name'] = kIsWeb
          ? Uri.parse('assets/assets/audio/$name')
          : File('assets/audio/$name').absolute.uri;
    }
    for (final asset in [
      ...VillageScene.audioLayers.keys,
      NoahCalling.choirAsset,
    ]) {
      AudioCache.instance.loadedFiles[asset] = kIsWeb
          ? Uri.parse('assets/assets/$asset')
          : File('assets/$asset').absolute.uri;
    }
    addTearDown(() async {
      unawaited(UiClickSound.dispose());
      AudioCache.instance = previous;
      for (final channel in channels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
  });
  await testMain();
}
