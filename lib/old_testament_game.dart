import 'package:flame/events.dart';
import 'package:flame/components.dart' show Component;
import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Route;

import 'cutscene_component.dart';
import 'level1.dart';
import 'keyed_art.dart';
import 'eden_cutscene.dart';
import 'war_cutscene.dart';
import 'genesis_audio.dart';
import 'genesis_music.dart';
import 'village_scene.dart';
import 'noah_calling.dart';
import 'story_chapter.dart';
import 'noah_music.dart';
import 'sword_sound.dart';
import 'gathering_game.dart';
import 'noah_matching_game.dart';

class OldTestamentGame extends FlameGame with HasKeyboardHandlerComponents {
  // The normal opening uses only the fullscreen movie.
  OldTestamentGame({
    this.playWarVideo = true,
    this.startAtGenesis = false,
    this.chapter,
    GenesisMusic? genesisMusic,
    SwordSound? noahChoir,
  }) : genesisMusic = genesisMusic ?? GenesisMusic(),
       noahMusic = NoahMusic(sound: noahChoir);

  final bool playWarVideo;
  final bool startAtGenesis;
  final StoryChapter? chapter;
  StoryChapter get initialChapter =>
      chapter ??
      (startAtGenesis ? StoryChapter.creation : StoryChapter.prologue);
  final GenesisMusic genesisMusic;
  final NoahMusic noahMusic;
  static const warVideoOverlay = 'warVideo';
  static const faceoffOverlay = 'faceoffVideo';
  static const luciferFallOverlay = 'luciferFallVideo';
  static const hellOverlay = 'hellScene';
  static const floodVideoOverlay = 'floodVideo';
  static const boardingVideoOverlay = 'boardingVideo';
  static const actArkVideoOverlay = 'actArkVideo';
  final floodPlaybackRequested = ValueNotifier(false);
  late final RouterComponent router;
  late final CutsceneComponent cutscene;
  late final EdenCutscene eden;
  late final WarCutscene war;
  late final Level1 kingdom;
  bool _fadeIntoGenesis = false;

  @override
  Color backgroundColor() => const Color(0xFF090E20);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Keep GameWidget's loading indicator visible until images are ready.
    // All later scenes reuse these decoded assets; no pixel cleanup at runtime.
    await images.loadAll([
      'bg_sky.png',
      'bg_sea.png',
      'AngelsSpriteSheetNew.png',
      'garden.png',
      'forbidden.png',
      'prepared/adampettingsheep.png',
      'prepared/sleepingadam.png',
      'prepared/adamandeveakbay.png',
      'prepared/evewalk-solid.png',
      'prepared/tree.png',
      'prepared/tree-picked.png',
      'prepared/aadameveforb.png',
      'prepared/adamwalking-solid.png',
      'prepared/evetalking-solid.png',
      'prepared/jesuswalking-solid.png',
      'prepared/jesusshocked-solid.png',
      'prepared/jesusangry-solid.png',
      'prepared/adampoint-solid.png',
      'prepared/evepoint-solid.png',
      'prepared/snake.png',
      'prepared/wasteland.png',
      'prepared/gathering-animals.png',
      'prepared/lionmove-clean.png',
      'prepared/elephants-clean.png',
      'prepared/giraffe-clean.png',
      'prepared/sheep-walk.png',
      'prepared/noahstatic-clean.png',
      'prepared/shehampeth-clean.png',
      'prepared/ark-clean.png',
      'prepared/build-noah-clean.png',
      'prepared/walkingnoah-clean.png',
      'prepared/ramp.png',
      'prepared/noahpoint-clean.png',
      'prepared/sadadameve-solid.png',
      'kingdom.png',
      'heaven.png',
      'prepared/angel_avatar.png',
      'prepared/${AngelPlayer.artAsset}',
      'prepared/devil.png',
      'prepared/angeldamage.png',
      'prepared/devildamage.png',
      if (!playWarVideo) 'prepared/warangels.png',
      'prepared/jesuswithadamandeve.png',
      for (final name in preparedArtNames) 'prepared/$name',
    ]);
    router = RouterComponent(
      initialRoute: initialChapter.route,
      routes: {
        'war': Route(
          () => war = WarCutscene(
            videoControlled: playWarVideo,
            onStarted: playWarVideo
                ? () => overlays.add(warVideoOverlay)
                : null,
            onFinished: () {
              overlays.remove(warVideoOverlay);
              router.pushReplacementNamed('Level1');
            },
          ),
          maintainState: false,
        ),
        'intro': Route(() {
          genesisMusic.start();
          return cutscene = CutsceneComponent(
            fadeIn: _fadeIntoGenesis,
            onFinished: () => router.pushReplacementNamed('eden'),
          );
        }, maintainState: false),
        'eden': Route(() {
          genesisMusic.start();
          return eden = EdenCutscene(
            onSerpentScene: genesisMusic.useSerpentTheme,
            onAwakening: genesisMusic.useAwakeningTheme,
            onJudgment: genesisMusic.useJudgmentTheme,
            onChase: genesisMusic.useChaseTheme,
            onFinished: () => router.pushReplacementNamed('ending'),
          );
        }, maintainState: false),
        'Level1': Route(
          () => kingdom = Level1(
            onContinue: () => router.pushReplacementNamed('intro'),
            onVictory: () => router.pushReplacementNamed('faceoff'),
          ),
          maintainState: false,
        ),
        'faceoff': Route(
          () => _FloodScene(onStarted: () => overlays.add(faceoffOverlay)),
          maintainState: false,
        ),
        'boss': Route(
          () => Level1(
            bossMode: true,
            reinforcements: 1,
            secondWaveSize: 0,
            heavenBattleEnabled: false,
            onVictory: () => router.pushReplacementNamed('luciferFall'),
          ),
          maintainState: false,
        ),
        'luciferFall': Route(
          () => _FloodScene(onStarted: () => overlays.add(luciferFallOverlay)),
          maintainState: false,
        ),
        'hell': Route(
          () => _FloodScene(onStarted: () => overlays.add(hellOverlay)),
          maintainState: false,
        ),
        'ending': Route(() {
          genesisMusic.start();
          return GardenEnding(
            alreadyFaded: true,
            onNoahTransition: genesisMusic.beginNoahTransition,
            onVillageTransition: () {
              genesisMusic.fadeOut();
              router.pushReplacementNamed('village');
            },
          );
        }, maintainState: false),
        'village': Route(
          () => VillageScene(
            onReturnToNoah: () => router.pushReplacementNamed('noahCalling'),
          ),
          maintainState: false,
        ),
        'noah': Route(() {
          genesisMusic.beginNoahTransition(skipSilence: true);
          return GardenEnding(
            alreadyFaded: true,
            startWithNoah: true,
            onVillageTransition: () {
              genesisMusic.fadeOut();
              router.pushReplacementNamed('village');
            },
          );
        }, maintainState: false),
        'noahCalling': Route(
          () => NoahCalling(
            music: noahMusic,
            onPrepareNext: () => overlays.add(floodVideoOverlay),
            onContinue: () => router.pushReplacementNamed('flood'),
          ),
          maintainState: false,
        ),
        'flood': Route(() {
          noahMusic.stop();
          genesisMusic.fadeOut();
          floodPlaybackRequested.value = true;
          return _FloodScene(onStarted: () => overlays.add(floodVideoOverlay));
        }, maintainState: false),
        'gathering': Route(
          () => GatheringGame(
            onContinue: () => router.pushReplacementNamed('noahMatching'),
          ),
          maintainState: false,
        ),
        'noahMatching': Route(
          () => NoahMatchingGame(
            onContinue: () => router.pushReplacementNamed('boarding'),
          ),
          maintainState: false,
        ),
        'boarding': Route(
          () =>
              _FloodScene(onStarted: () => overlays.add(boardingVideoOverlay)),
          maintainState: false,
        ),
        'actArk': Route(
          () => _FloodScene(onStarted: () => overlays.add(actArkVideoOverlay)),
          maintainState: false,
        ),
      },
    );
    await add(router);
  }

  @override
  void update(double dt) {
    super.update(dt);
    genesisMusic.update(dt);
  }

  void finishFlood() {
    if (router.currentRoute.name != 'flood') return;
    overlays.remove(floodVideoOverlay);
    router.pushReplacementNamed('gathering');
  }

  void finishFaceoff() => _finishPrologue('faceoff', faceoffOverlay, 'boss');
  void finishLuciferFall() =>
      _finishPrologue('luciferFall', luciferFallOverlay, 'hell');
  void finishHell() {
    if (router.currentRoute.name != 'hell') return;
    _fadeIntoGenesis = true;
    _finishPrologue('hell', hellOverlay, 'intro');
  }

  void _finishPrologue(String route, String overlay, String next) {
    if (router.currentRoute.name != route) return;
    overlays.remove(overlay);
    router.pushReplacementNamed(next);
  }

  void finishBoarding() {
    if (router.currentRoute.name != 'boarding') return;
    overlays.remove(boardingVideoOverlay);
    router.pushReplacementNamed('actArk');
  }

  @override
  void onRemove() {
    genesisMusic.dispose();
    noahMusic.dispose();
    floodPlaybackRequested.dispose();
    for (final scene in descendants().whereType<NoahMatchingGame>()) {
      scene.disposeScene();
    }
    for (final scene in descendants().whereType<GatheringGame>()) {
      scene.disposeScene();
    }
    for (final scene in descendants().whereType<NoahCalling>()) {
      scene.disposeScene();
    }
    for (final scene in descendants().whereType<VillageScene>()) {
      scene.disposeScene();
    }
    // GameWidget detaches the game without removing each child component.
    for (final level in descendants().whereType<Level1>()) {
      level.disposeAudio();
    }
    for (final audio in descendants().whereType<GenesisAudio>()) {
      audio.disposeAudio();
    }
    super.onRemove();
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      genesisMusic.pause();
      noahMusic.pause();
      for (final scene in descendants().whereType<NoahMatchingGame>()) {
        scene.pauseAudio();
      }
      for (final scene in descendants().whereType<GatheringGame>()) {
        scene.pauseAudio();
      }
      for (final scene in descendants().whereType<NoahCalling>()) {
        scene.pauseAudio();
      }
      for (final scene in descendants().whereType<VillageScene>()) {
        scene.pauseAudio();
      }
      for (final level in descendants().whereType<Level1>()) {
        level.stopMovement();
      }
      for (final audio in descendants().whereType<GenesisAudio>()) {
        audio.pauseAudio();
      }
    } else {
      genesisMusic.resume();
      noahMusic.resume();
      for (final scene in descendants().whereType<NoahMatchingGame>()) {
        scene.resumeAudio();
      }
      for (final scene in descendants().whereType<GatheringGame>()) {
        scene.resumeAudio();
      }
      for (final scene in descendants().whereType<NoahCalling>()) {
        scene.resumeAudio();
      }
      for (final scene in descendants().whereType<VillageScene>()) {
        scene.resumeAudio();
      }
      for (final level in descendants().whereType<Level1>()) {
        level.resumeBattleAudio();
      }
      for (final audio in descendants().whereType<GenesisAudio>()) {
        audio.resumeAudio();
      }
    }
    super.lifecycleStateChange(state);
  }
}

class _FloodScene extends Component {
  _FloodScene({required this.onStarted});
  final VoidCallback onStarted;
  @override
  void onMount() {
    super.onMount();
    onStarted();
  }
}
