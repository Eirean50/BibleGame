import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'keyed_art.dart';
import 'battle_loss_screen.dart';
import 'sword_sound.dart';
import 'ui_click_sound.dart';

/// Playable angel-led team battle before the Genesis story.
class Level1 extends PositionComponent with KeyboardHandler, TapCallbacks {
  Level1({
    this.onContinue,
    this.onVictory,
    this.bossMode = false,
    SwordSound? explosionSound,
    SwordSound? swordSound,
    SwordSound? enemySound,
    SwordSound? ambienceSound,
    SwordSound? defeatSound,
    this.reinforcements = 3,
    this.secondWaveSize = 8,
    this.heavenBattleEnabled = true,
  }) : _explosionSound =
           explosionSound ??
           SwordSound(
             asset: 'audio/genesis_explosion.wav',
             volume: .7,
             mixWithOthers: true,
           ),
       _swordSound = swordSound ?? SwordSound(),
       _enemySound = enemySound ?? SwordSound(),
       _defeatSound =
           defeatSound ?? SwordSound(asset: defeatAudioAsset, volume: 0.85),
       _ambienceSound =
           ambienceSound ??
           SwordSound(asset: battleAudioAsset, volume: 0.65, loop: true);

  final VoidCallback? onContinue;
  final VoidCallback? onVictory;
  final bool bossMode;
  final SwordSound _explosionSound;
  static const michaelBossHealth = 1000, luciferBossHealth = 1500;
  static const bossSpawnInterval = 8.0;
  double _bossSpawnClock = 0;
  int _bossSpawnCount = 0;
  double _victoryElapsed = -1;
  bool _exploded = false;
  Sprite? _victorySheet, _minionSheet, _minionDamage;
  final List<Sprite> _victoryFrames = [];
  double _bossEntry = 0;
  bool get isCelebrating => _victoryElapsed >= 0;
  bool get isQuaking =>
      isCelebrating &&
      !bossMode &&
      _inHeaven &&
      _victoryElapsed >= 2.2 &&
      _victoryElapsed < 3.2;
  double get victoryFade => !isCelebrating
      ? 0
      : bossMode
      ? (_victoryElapsed / 1.3).clamp(0.0, 1.0)
      : ((_victoryElapsed - 3.2) / 1.2).clamp(0.0, 1.0);
  final SwordSound _swordSound;
  final SwordSound _enemySound;
  final SwordSound _ambienceSound;
  final SwordSound _defeatSound;
  static const battleAudioAsset = 'audio/warnew_battle.m4a';
  static const defeatAudioAsset = "audio/Tim Curry's devil laugh (legend).mp3";
  final int reinforcements;
  final int secondWaveSize;
  final bool heavenBattleEnabled;
  static const heavenTransitionDuration = 4.0;
  bool _inHeaven = false;
  bool get isInHeaven => _inHeaven;
  bool _transitioningToHeaven = false;
  bool get isTransitioningToHeaven => _transitioningToHeaven;
  double _transitionElapsed = 0;
  RectangleComponent? _transitionVeil;
  double get heavenTransitionOpacity => _transitionVeil?.opacity ?? 0;
  late final Sprite _heavenSprite;
  final _waveEnemies = <DevilEnemy>[];
  final _waveAllies = <KingdomFighter>[];
  final _gateArrivals = <KingdomFighter, _GateArrival>{};
  final _waveHealthBars = <FighterHealthBar>[];
  final _enteringEnemies = <KingdomFighter>{};
  bool _secondWaveSpawned = false;
  bool get _wavePending => !_secondWaveSpawned && secondWaveSize > 0;
  final allies = <KingdomFighter>[];
  final additionalEnemies = <DevilEnemy>[];
  Iterable<KingdomFighter> get angelTeam => [player, ...allies];
  Iterable<KingdomFighter> get devilTeam => [enemy, ...additionalEnemies];
  Iterable<KingdomFighter> get fighters => [...angelTeam, ...devilTeam];
  bool get battleOver =>
      isCelebrating ||
      _transitioningToHeaven ||
      player.isDefeated ||
      (bossMode
          ? enemy.isDefeated
          : (!_wavePending &&
                devilTeam.every((fighter) => fighter.isDefeated)));
  final _aiCooldowns = <KingdomFighter, double>{};
  final _aiTargets = <KingdomFighter, KingdomFighter>{};
  bool _ambiencePlaying = false;
  static const ultimateCooldown = 30.0;
  static const ultimateHealing = 35;
  static const ultimateDamage = 50;
  double ultimateCooldownRemaining = 0;
  bool get canUseUltimate =>
      _ready &&
      (!bossMode || _bossEntry >= 1.2) &&
      !_leaving &&
      !player.isDefeated &&
      !battleOver &&
      !player.isUltimateActive &&
      ultimateCooldownRemaining <= 0;
  late final SpriteComponent backdrop;
  late final AngelPlayer player;
  late final Sprite _allySheet;
  late final Sprite _allyDamageSprite;
  late final DevilEnemy enemy;
  late final Sprite _devilLaughSheet;
  late final List<Sprite> _devilLaughFrames;
  late final JoystickComponent joystick;
  late final TextComponent _hint;
  late final KingdomButton attackButton;
  late final KingdomButton ultimateButton;
  late final KingdomButton continueButton;
  late final KingdomButton retryButton;
  BattleLossScreen? lossScreen;
  bool _ready = false;
  bool _spawned = false;
  bool _leaving = false;
  bool _retryShown = false;
  static const sceneZoom = 1.45;

  static final movementKeys = {
    LogicalKeyboardKey.keyW,
    LogicalKeyboardKey.keyA,
    LogicalKeyboardKey.keyS,
    LogicalKeyboardKey.keyD,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowRight,
  };

  double get movementSpeed => math.min(size.x, size.y) * 0.45;

  // Current arena's door threshold, transformed by the backdrop's cover zoom.
  Vector2 get kingdomGatePosition =>
      backdrop.position +
      Vector2(0, backdrop.height * ((_inHeaven ? 0.43 : 0.545) - 0.5));

  @override
  Future<void> onLoad() async {
    backdrop = SpriteComponent(
      sprite: await Sprite.load('kingdom.png'),
      anchor: Anchor.center,
      priority: -1000,
    );
    _heavenSprite = await Sprite.load('heaven.png');
    player = AngelPlayer(await loadKeyedArt(AngelPlayer.artAsset));
    _allySheet = await loadKeyedArt('angel_avatar.png');
    _allyDamageSprite = await loadKeyedArt('angeldamage.png');
    if (bossMode) {
      enemy = LuciferEnemy(await loadKeyedArt('lucifer-cutout.png'));
      player.setHealthLimit(michaelBossHealth);
      enemy.setHealthLimit(luciferBossHealth);
      _inHeaven = true;
      backdrop.sprite = _heavenSprite;
      _minionSheet = await loadKeyedArt('devil.png');
      _minionDamage = await loadKeyedArt('devildamage.png');
    } else {
      enemy = DevilEnemy(
        await loadKeyedArt('devil.png'),
        await loadKeyedArt('devildamage.png'),
      );
    }
    if (onVictory != null && !bossMode) {
      _victorySheet = await loadKeyedArt('angelwin-cutout.png');
      // Full raised-sword poses from the supplied victory atlas.
      for (final crop in const [
        Rect.fromLTWH(.368, 0, .14, .475),
        Rect.fromLTWH(.66, .02, .15, .46),
        Rect.fromLTWH(.20, .48, .145, .475),
      ]) {
        _victoryFrames.add(
          Sprite(
            _victorySheet!.image,
            srcPosition: Vector2(
              crop.left * _victorySheet!.image.width,
              crop.top * _victorySheet!.image.height,
            ),
            srcSize: Vector2(
              crop.width * _victorySheet!.image.width,
              crop.height * _victorySheet!.image.height,
            ),
          ),
        );
      }
    }
    _devilLaughSheet = await loadKeyedArt('devil_laugh.png');
    _devilLaughFrames = [
      for (final crop in const [
        Rect.fromLTRB(570, 980, 880, 1510),
        Rect.fromLTRB(975, 980, 1345, 1510),
        Rect.fromLTRB(1390, 980, 1805, 1510),
        Rect.fromLTRB(1825, 980, 2240, 1510),
      ])
        Sprite(
          _devilLaughSheet.image,
          srcPosition: Vector2(
            crop.left / 2752 * _devilLaughSheet.image.width,
            crop.top / 1536 * _devilLaughSheet.image.height,
          ),
          srcSize: Vector2(
            crop.width / 2752 * _devilLaughSheet.image.width,
            crop.height / 1536 * _devilLaughSheet.image.height,
          ),
        ),
    ];
    for (var i = 0; i < reinforcements; i++) {
      allies.add(
        KingdomFighter(
          Sprite(_allySheet.image.clone()),
          Sprite(_allyDamageSprite.image.clone()),
          isDevil: false,
        ),
      );
      additionalEnemies.add(
        DevilEnemy(
          await loadKeyedArt('devil.png'),
          await loadKeyedArt('devildamage.png'),
        ),
      );
    }
    for (final fighter in [...allies, ...devilTeam]) {
      _configureAi(fighter);
    }
    player.onAttack = () => unawaited(_swordSound.play());
    enemy.onAttack = () => unawaited(_enemySound.play());
    player.onStrike = () {
      for (final target in devilTeam) {
        _strike(player, target, 25);
      }
    };
    // Keep direct attacks useful before the first AI update as well.
    _aiTargets[enemy] = player;
    player.onUltimateStrike = () {
      if (_leaving || _transitioningToHeaven || player.isDefeated) return;
      for (final target in devilTeam) {
        if (!target.isDefeated &&
            player.position.distanceTo(target.position) <= player.height * 2) {
          target.takeDamage(ultimateDamage);
        }
      }
    };
    joystick = JoystickComponent(
      knob: CircleComponent(
        radius: 22,
        paint: Paint()..color = const Color(0xD9FFE6B7),
      ),
      background: CircleComponent(
        radius: 54,
        paint: Paint()..color = const Color(0x80503F64),
        children: [
          CircleComponent(
            radius: 54,
            paint: Paint()
              ..color = const Color(0xB3FFE6B7)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          ),
        ],
      ),
    );
    _hint = TextComponent(
      text: 'Galaw: joystick / WASD  |  Attack: Space  |  Ulti: Q (heal + attack)',
      anchor: Anchor.bottomCenter,
      textRenderer: TextPaint(
        style: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 13,
          color: Color(0xFFFFF2D7),
          shadows: [Shadow(color: Color(0xFF211C26), blurRadius: 5)],
        ),
      ),
    );
    attackButton = KingdomButton(
      label: 'ATTACK',
      onPressed: attack,
      circular: true,
    );
    ultimateButton = KingdomButton(label: 'ULTI [Q]', onPressed: useUltimate);
    continueButton = KingdomButton(
      label: 'GENESIS >',
      onPressed: continueToGenesis,
    );
    retryButton = KingdomButton(
      label: 'ULITIN LABAN',
      onPressed: restartBattle,
    );
    await addAll([
      backdrop,
      ...allies,
      ...additionalEnemies,
      player,
      enemy,
      for (final fighter in angelTeam)
        if (!bossMode || !identical(fighter, player))
          FighterHealthBar(
            fighter,
            const Color(0xFF72E6A1),
            isPlayer: identical(fighter, player),
          ),
      for (final fighter in devilTeam)
        if (!bossMode || !identical(fighter, enemy))
          FighterHealthBar(fighter, const Color(0xFFF16D76)),
      if (bossMode) BossHealthHud(this),
      joystick,
      attackButton,
      ultimateButton,
      if (onContinue != null) continueButton,
      _hint,
    ]);
    _ready = true;
    _layout();
  }

  @override
  void onMount() {
    super.onMount();
    resumeBattleAudio();
  }

  void resumeBattleAudio() {
    if (!_ready || _leaving || _ambiencePlaying) {
      return;
    }
    _ambiencePlaying = true;
    unawaited(_ambienceSound.play());
  }

  @override
  void onGameResize(Vector2 size) {
    final previousSize = this.size.clone();
    super.onGameResize(size);
    this.size.setFrom(size);
    if (_ready && previousSize.x > 0 && previousSize.y > 0) {
      for (final fighter in fighters) {
        fighter.position.setValues(
          fighter.x / previousSize.x * size.x,
          fighter.y / previousSize.y * size.y,
        );
      }
    }
    _layout();
  }

  void _layout() {
    if (!_ready || size.x <= 0 || size.y <= 0) return;
    final source = backdrop.sprite!.srcSize;
    final zoom =
        math.max(size.x / source.x, size.y / source.y) *
        (_inHeaven ? 1.0 : sceneZoom);
    backdrop.size.setFrom(source * zoom);
    backdrop.position.setFrom(size / 2);
    // Bring the fight closer while keeping both fighters visible on narrow screens.
    final height = math.min(
      (size.y * 0.26 * sceneZoom).clamp(64.0, 210.0),
      size.x * 0.4,
    );
    player.size.setValues(height * 0.96, height);
    enemy.size.setFrom(player.size);
    for (final fighter in [...allies, ...additionalEnemies]) {
      fighter.size.setFrom(player.size);
      fighter.priority = -10;
    }
    if (!_spawned) {
      _placeFighters();
      _spawned = true;
    }
    joystick.scale.setAll((size.y / 430).clamp(0.7, 1.0));
    final radius = joystick.width * joystick.scale.x / 2;
    joystick.position.setValues(20 + radius, size.y - 28 - radius);
    attackButton.scale.setFrom(joystick.scale);
    attackButton.position.setValues(size.x - 20 - radius, size.y - 28 - radius);
    ultimateButton.scale.setFrom(joystick.scale);
    ultimateButton.position.setValues(
      math.min(attackButton.x, size.x - 12 - 78 * joystick.scale.x),
      attackButton.y - radius - 32 * joystick.scale.x,
    );
    continueButton.position.setValues(size.x / 2, 32);
    retryButton.position.setValues(size.x / 2, 84);
    _hint.position.setValues(size.x / 2, size.y - 6);
    _hint.scale.setAll(math.min(1, (size.x - 24) / _hint.width));
    for (final fighter in fighters) {
      _keepFighterOnScreen(fighter);
    }
    for (final entry in _gateArrivals.entries) {
      _positionArrivingAlly(entry.key, entry.value);
    }
    lossScreen?.resize(size);
    _transitionVeil?.size.setFrom(size);
  }

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event.logicalKey == LogicalKeyboardKey.keyQ) {
      if (event is KeyDownEvent) useUltimate();
      return false;
    }
    if (event.logicalKey == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) attack();
      return false;
    }
    return !movementKeys.contains(event.logicalKey);
  }

  @override
  void onTapUp(TapUpEvent event) {
    // A tap on the movement pad must not also swing the sword.
    if (joystick.toRect().contains(event.localPosition.toOffset())) return;
    attack();
  }

  void attack() {
    if (bossMode && _bossEntry < 1.2) return;
    if (!_ready ||
        _leaving ||
        isCelebrating ||
        _transitioningToHeaven ||
        player.isDefeated ||
        !player.startAttack()) {
      return;
    }
  }

  void useUltimate() {
    if (!canUseUltimate) return;
    ultimateCooldownRemaining = ultimateCooldown;
    player.heal(ultimateHealing);
    for (final ally in allies) {
      if (player.position.distanceTo(ally.position) <= player.height * 2) {
        ally.heal(ultimateHealing);
      }
    }
    player.startUltimate();
    unawaited(_swordSound.play());
    _updateUltimateButton();
  }

  void _updateUltimateButton() {
    ultimateButton.label = ultimateCooldownRemaining > 0
        ? 'ULTI ${ultimateCooldownRemaining.ceil()}s'
        : 'ULTI [Q]';
    ultimateButton.enabled = canUseUltimate;
  }

  void continueToGenesis() {
    if (!_ready ||
        _leaving ||
        isCelebrating ||
        _transitioningToHeaven ||
        player.isDefeated ||
        onContinue == null) {
      return;
    }
    _leaving = true;
    stopMovement();
    onContinue!();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_ready || _leaving) return;
    if (bossMode && _bossEntry < 1.2) {
      _bossEntry += dt;
      return;
    }
    if (isCelebrating) {
      _updateVictory(dt);
      return;
    }
    if (_transitioningToHeaven) {
      _updateHeavenTransition(dt);
      return;
    }
    if (!bossMode &&
        !player.isDefeated &&
        _wavePending &&
        devilTeam.every((fighter) => fighter.isDefeated)) {
      _spawnSecondWave();
    }
    ultimateCooldownRemaining = math.max(0, ultimateCooldownRemaining - dt);
    _updateUltimateButton();
    if (battleOver) {
      if (!_retryShown) {
        stopMovement(keepBattleAudio: true);
        _retryShown = true;
        if (player.isDefeated) {
          player.cancelUltimate();
          for (final devil in devilTeam.whereType<DevilEnemy>()) {
            if (!devil.isDefeated) devil.startLaughing(_devilLaughFrames);
          }
          unawaited(_defeatSound.play());
          final lossRetry = KingdomButton(
            label: 'ULITIN LABAN',
            onPressed: restartBattle,
          )..enabled = false;
          lossScreen = BattleLossScreen(
            retryButton: lossRetry,
            onRevealed: () => lossRetry.enabled = true,
          )..resize(size);
          add(lossScreen!);
        } else if (onVictory != null || bossMode) {
          _beginVictory();
          return;
        } else if (heavenBattleEnabled && !_inHeaven) {
          _beginHeavenTransition();
          return;
        } else {
          add(retryButton);
        }
      }
    }
    if (player.isDefeated) {
      return;
    }
    // Read current hardware state so releases outside the game do not leave
    // a cached direction stuck when the window regains focus.
    final keys = HardwareKeyboard.instance.logicalKeysPressed;
    bool pressed(LogicalKeyboardKey a, LogicalKeyboardKey b) =>
        keys.contains(a) || keys.contains(b);
    final direction = Vector2(
      (pressed(LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight)
              ? 1
              : 0) -
          (pressed(LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft)
              ? 1
              : 0),
      (pressed(LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown) ? 1 : 0) -
          (pressed(LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp)
              ? 1
              : 0),
    );
    direction.add(joystick.relativeDelta);
    if (direction.length2 > 1) direction.normalize();
    player.isMoving =
        !player.isHurt && !player.isUltimateActive && direction.length2 > 0.001;
    if (player.isMoving) {
      if (!player.isAttacking && direction.x.abs() > 0.01) {
        player.scale.x = direction.x < 0 ? -1 : 1;
      }
      player.position.add(direction * movementSpeed * dt);
      _keepPlayerOnScreen();
    }
    if (!battleOver) {
      if (bossMode) {
        _bossSpawnClock += math.min(dt, .25);
        if (_bossSpawnClock >= bossSpawnInterval) {
          _bossSpawnClock = 0;
          _spawnBossSupport();
        }
      }
      for (final fighter in [...allies, ...devilTeam]) {
        _updateAi(fighter, dt);
      }
      _separateTeam(allies, dt);
      _separateTeam(devilTeam.toList(), dt);
    }
  }

  void _placeFighters() {
    player.position.setValues(size.x * 0.32, size.y * 0.62);
    enemy.position.setValues(size.x * 0.76, size.y * 0.62);
    player.scale.x = 1;
    enemy.scale.x = -1;
    for (var i = 0; i < allies.length; i++) {
      final lane = [0.24, 0.43, 0.82][i % 3];
      allies[i].position.setValues(size.x * 0.40, size.y * lane);
      additionalEnemies[i].position.setValues(size.x * 0.76, size.y * lane);
      allies[i].scale.x = 1;
      additionalEnemies[i].scale.x = -1;
    }
  }

  void _configureAi(KingdomFighter fighter) {
    _aiCooldowns[fighter] = 0.8;
    fighter.onStrike = () {
      final target = _aiTargets[fighter];
      if (target != null) {
        _strike(
          fighter,
          target,
          bossMode && identical(fighter, enemy)
              ? 18
              : fighter.isDevil
              ? 10
              : 12,
        );
      }
    };
  }

  void _beginVictory() {
    stopMovement(keepBattleAudio: true);
    player.cancelUltimate();
    _victoryElapsed = 0;
    attackButton.enabled = false;
    ultimateButton.enabled = false;
    continueButton.enabled = false;
    _hint.text = bossMode ? 'Lucifer has fallen.' : 'Victory of the angels!';
    for (final fighter in angelTeam) {
      if (!fighter.isDefeated && _victoryFrames.isNotEmpty) {
        fighter.victoryFrames = _victoryFrames;
      }
    }
  }

  void _updateVictory(double dt) {
    _victoryElapsed += dt;
    if (!bossMode && !_inHeaven && heavenBattleEnabled) {
      if (_victoryElapsed >= 2.2) {
        _victoryElapsed = -1;
        _beginHeavenTransition();
      }
      return;
    }
    if (!bossMode && _victoryElapsed >= 2.2 && !_exploded) {
      _exploded = true;
      unawaited(_explosionSound.play());
    }
    unawaited(_ambienceSound.setGain(1 - victoryFade));
    if (_victoryElapsed >= (bossMode ? 1.3 : 4.4)) {
      _leaving = true;
      stopMovement();
      onVictory?.call();
    }
  }

  @override
  void renderTree(Canvas canvas) {
    canvas.save();
    if (isQuaking) {
      final strength = 7 * (3.2 - _victoryElapsed);
      canvas.translate(
        math.sin(_victoryElapsed * 91) * strength,
        math.cos(_victoryElapsed * 73) * strength,
      );
    }
    super.renderTree(canvas);
    canvas.restore();
    final fade = math.max(
      victoryFade,
      bossMode ? (1 - _bossEntry / 1.2).clamp(0.0, 1.0) : 0.0,
    );
    if (fade > 0) {
      canvas.drawRect(
        size.toRect(),
        Paint()..color = Colors.black.withValues(alpha: fade),
      );
    }
  }

  void _spawnBossSupport() {
    // Retire defeated reinforcements before adding new ones, keeping long
    // fights bounded in both live units and retained image handles.
    for (final fighter in [..._waveAllies, ..._waveEnemies]) {
      if (!fighter.isDefeated) continue;
      for (final bar
          in _waveHealthBars
              .where((b) => identical(b.fighter, fighter))
              .toList()) {
        bar.removeFromParent();
        _waveHealthBars.remove(bar);
      }
      allies.remove(fighter);
      additionalEnemies.remove(fighter);
      _waveAllies.remove(fighter);
      _waveEnemies.remove(fighter);
      _aiCooldowns.remove(fighter);
      _aiTargets.remove(fighter);
      _aiTargets.removeWhere((_, target) => identical(target, fighter));
      _enteringEnemies.remove(fighter);
      fighter.removeFromParent();
    }
    _bossSpawnCount++;
    for (final devil in [false, true]) {
      final team = devil ? additionalEnemies : allies;
      if (team.where((f) => !f.isDefeated).length >= 4) continue;
      final KingdomFighter fighter = devil
          ? DevilEnemy(
              Sprite(_minionSheet!.image.clone()),
              Sprite(_minionDamage!.image.clone()),
            )
          : KingdomFighter(
              Sprite(_allySheet.image.clone()),
              Sprite(_allyDamageSprite.image.clone()),
              isDevil: false,
            );
      fighter.size.setFrom(player.size);
      fighter.position.setValues(
        devil ? size.x - fighter.width / 2 - 8 : fighter.width / 2 + 8,
        size.y * (.25 + (_bossSpawnCount % 3) * .23),
      );
      fighter.scale.x = devil ? -1 : 1;
      if (fighter is DevilEnemy) {
        additionalEnemies.add(fighter);
        _waveEnemies.add(fighter);
      } else {
        allies.add(fighter);
        _waveAllies.add(fighter);
      }
      _configureAi(fighter);
      final bar = FighterHealthBar(
        fighter,
        devil ? const Color(0xFFF16D76) : const Color(0xFF72E6A1),
      );
      _waveHealthBars.add(bar);
      addAll([fighter, bar]);
    }
  }

  void _spawnSecondWave() {
    _secondWaveSpawned = true;
    final rows = (secondWaveSize / 2).ceil();
    for (var i = 0; i < secondWaveSize; i++) {
      final fromLeft = i.isEven;
      final row = i ~/ 2;
      // Each fighter owns image clones, just like the initial team.
      final fighter = DevilEnemy(
        Sprite(enemy._sheet.image.clone()),
        Sprite(enemy.damageSprite.image.clone()),
      );
      fighter.size.setFrom(player.size);
      fighter.priority = -10;
      fighter.scale.x = fromLeft ? 1 : -1;
      final offset = fighter.width / 2 + 16 + row * fighter.width * 0.35;
      fighter.position.setValues(
        fromLeft ? -offset : size.x + offset,
        size.y * (0.22 + 0.60 * (row + 0.5) / rows),
      );
      _waveEnemies.add(fighter);
      additionalEnemies.add(fighter);
      _enteringEnemies.add(fighter);
      _keepFighterOnScreen(fighter);
      _configureAi(fighter);
      final bar = FighterHealthBar(fighter, const Color(0xFFF16D76));
      _waveHealthBars.add(bar);
      addAll([fighter, bar]);
    }
    for (var i = 0; i < secondWaveSize; i++) {
      final ally = KingdomFighter(
        Sprite(_allySheet.image.clone()),
        Sprite(_allyDamageSprite.image.clone()),
        isDevil: false,
      );
      ally.size.setFrom(player.size);
      ally.priority = -10;
      ally.arrivalOpacity = 0;
      final arrival = _GateArrival(i, -i * 0.22);
      _waveAllies.add(ally);
      allies.add(ally);
      _gateArrivals[ally] = arrival;
      _positionArrivingAlly(ally, arrival);
      _configureAi(ally);
      final bar = FighterHealthBar(ally, const Color(0xFF72E6A1));
      _waveHealthBars.add(bar);
      addAll([ally, bar]);
    }
  }

  void _positionArrivingAlly(KingdomFighter ally, _GateArrival arrival) {
    final progress = (arrival.elapsed / 1.2).clamp(0.0, 1.0);
    final start = kingdomGatePosition - Vector2(0, ally.height * 0.45);
    final destination = Vector2(
      size.x * (0.20 + 0.60 * (arrival.index + 0.5) / secondWaveSize),
      size.y * (arrival.index.isEven ? 0.66 : 0.82),
    );
    ally.position.setFrom(start + (destination - start) * progress);
    ally.scale.x = destination.x < start.x ? -1 : 1;
    ally.arrivalOpacity = (arrival.elapsed / 0.3).clamp(0.0, 1.0);
    _keepFighterOnScreen(ally);
  }

  void restartBattle() {
    if (!_ready || _leaving) return;
    _transitionVeil?.removeFromParent();
    _transitionVeil = null;
    _transitioningToHeaven = false;
    _transitionElapsed = 0;
    _victoryElapsed = -1;
    _exploded = false;
    _bossSpawnClock = 0;
    _bossSpawnCount = 0;
    unawaited(_explosionSound.stop());
    unawaited(_ambienceSound.setGain(1));
    attackButton.enabled = true;
    continueButton.enabled = true;
    _resetBattle();
  }

  void _beginHeavenTransition() {
    _transitioningToHeaven = true;
    _transitionElapsed = 0;
    player.cancelUltimate();
    attackButton.enabled = false;
    continueButton.enabled = false;
    _updateUltimateButton();
    _transitionVeil = RectangleComponent(
      size: size.clone(),
      paint: Paint()..color = const Color(0xFFFFF4D5),
      priority: 20000,
    )..opacity = 0;
    add(_transitionVeil!);
  }

  void _updateHeavenTransition(double dt) {
    _transitionElapsed = math.min(
      heavenTransitionDuration,
      _transitionElapsed + dt,
    );
    const half = heavenTransitionDuration / 2;
    if (!_inHeaven && _transitionElapsed >= half) {
      // Reset behind the fully opaque veil so defeated bodies never pop in.
      _inHeaven = true;
      backdrop.sprite = _heavenSprite;
      _resetBattle(keepBattleAudio: true);
      _layout();
    }
    final fade = _transitionElapsed <= half
        ? _transitionElapsed / half
        : (heavenTransitionDuration - _transitionElapsed) / half;
    _transitionVeil?.opacity = Curves.easeInOut.transform(fade.clamp(0.0, 1.0));
    if (_transitionElapsed >= heavenTransitionDuration) {
      // Discard joystick input held during the transition before combat resumes.
      stopMovement(keepBattleAudio: true);
      _transitioningToHeaven = false;
      _transitionVeil?.removeFromParent();
      _transitionVeil = null;
      attackButton.enabled = true;
      continueButton.enabled = true;
      _updateUltimateButton();
    }
  }

  void _resetBattle({bool keepBattleAudio = false}) {
    _hint.text =
        'Galaw: joystick / WASD  |  Attack: Space  |  Ulti: Q (heal + attack)';
    stopMovement(keepBattleAudio: keepBattleAudio);
    lossScreen?.removeFromParent();
    lossScreen = null;
    for (final fighter in _waveEnemies) {
      additionalEnemies.remove(fighter);
      _aiCooldowns.remove(fighter);
      fighter.removeFromParent();
    }
    for (final ally in _waveAllies) {
      allies.remove(ally);
      _aiCooldowns.remove(ally);
      ally.removeFromParent();
    }
    for (final bar in _waveHealthBars) {
      bar.removeFromParent();
    }
    _waveEnemies.clear();
    _waveAllies.clear();
    _gateArrivals.clear();
    _waveHealthBars.clear();
    _enteringEnemies.clear();
    _secondWaveSpawned = false;
    for (final fighter in fighters) {
      fighter.victoryFrames = null;
      fighter.arrivalOpacity = 1;
      fighter.restoreHealth();
    }
    _aiTargets.clear();
    _aiTargets[enemy] = player;
    for (final fighter in _aiCooldowns.keys) {
      _aiCooldowns[fighter] = 0.8;
    }
    player.cancelUltimate();
    ultimateCooldownRemaining = 0;
    _updateUltimateButton();
    resumeBattleAudio();
    _placeFighters();
    for (final fighter in fighters) {
      _keepFighterOnScreen(fighter);
    }
    if (_retryShown) retryButton.removeFromParent();
    _retryShown = false;
  }

  void _updateAi(KingdomFighter fighter, double dt) {
    if (fighter.isDefeated) return;
    final cooldown = math.max(0.0, (_aiCooldowns[fighter] ?? 0) - dt);
    _aiCooldowns[fighter] = cooldown;
    fighter.isMoving = false;
    final arrival = _gateArrivals[fighter];
    if (arrival != null) {
      arrival.elapsed += math.min(dt, 0.1);
      _positionArrivingAlly(fighter, arrival);
      fighter.isMoving = arrival.elapsed > 0;
      if (arrival.elapsed >= 1.2) _gateArrivals.remove(fighter);
      return;
    }
    if (fighter.isAttacking || fighter.isHurt) return;
    if (_enteringEnemies.contains(fighter)) {
      final fromLeft = fighter.scale.x > 0;
      final edge = fromLeft
          ? fighter.width / 2 + 8
          : size.x - fighter.width / 2 - 8;
      final distance = edge - fighter.x;
      final travel = movementSpeed * 0.8 * math.min(dt, 0.1);
      fighter.isMoving = true;
      if (distance.abs() <= travel) {
        fighter.x = edge;
        _enteringEnemies.remove(fighter);
      } else {
        fighter.x += distance.sign * travel;
      }
      return;
    }
    // Commit to a living opponent so nearby pairs do not continually swap
    // targets and converge on the same fighter in the middle of the screen.
    var target = _aiTargets[fighter];
    if (target == null ||
        target.isDefeated ||
        _gateArrivals.containsKey(target)) {
      final opponents =
          (fighter.isDevil ? angelTeam : devilTeam)
              .where(
                (candidate) =>
                    !candidate.isDefeated &&
                    !_gateArrivals.containsKey(candidate),
              )
              .toList()
            ..sort(
              (a, b) => fighter.position
                  .distanceToSquared(a.position)
                  .compareTo(fighter.position.distanceToSquared(b.position)),
            );
      if (opponents.isEmpty) return;
      target = opponents.first;
    }
    _aiTargets[fighter] = target;
    final delta = target.position - fighter.position;
    // The isolated practice duel retains its guard distance.
    if (!bossMode && reinforcements == 0 && delta.length > player.height * 2) {
      return;
    }
    if (delta.x.abs() > 1) fighter.scale.x = delta.x < 0 ? -1 : 1;
    final stopDistance = (fighter.height + target.height) * 0.31;
    if (delta.length > stopDistance || delta.y.abs() > fighter.height * 0.35) {
      fighter.isMoving = true;
      final travel = math.min(
        movementSpeed * 0.48 * math.min(dt, 0.1),
        delta.length,
      );
      fighter.position.add(delta.normalized() * travel);
      _keepFighterOnScreen(fighter);
    } else if (cooldown <= 0 && fighter.startAttack()) {
      _aiCooldowns[fighter] = fighter.isDevil ? 1.2 : 1.05;
    }
  }

  void _separateTeam(List<KingdomFighter> team, double dt) {
    for (var i = 0; i < team.length; i++) {
      for (var j = i + 1; j < team.length; j++) {
        final a = team[i], b = team[j];
        if (a.isDefeated ||
            b.isDefeated ||
            _enteringEnemies.contains(a) ||
            _enteringEnemies.contains(b) ||
            _gateArrivals.containsKey(a) ||
            _gateArrivals.containsKey(b)) {
          continue;
        }
        final delta = a.position - b.position;
        final distance = delta.length;
        final spacing = (a.width + b.width) * 0.24;
        if (distance >= spacing) continue;
        final push =
            (distance > 0.01 ? delta / distance : Vector2(0, 1)) *
            math.min((spacing - distance) / 2, movementSpeed * dt * 0.2);
        a.position.add(push);
        b.position.sub(push);
        _keepFighterOnScreen(a);
        _keepFighterOnScreen(b);
      }
    }
  }

  void _strike(KingdomFighter attacker, KingdomFighter target, int damage) {
    if (_leaving ||
        battleOver ||
        attacker.isDefeated ||
        target.isDefeated ||
        _gateArrivals.containsKey(target)) {
      return;
    }
    final delta = target.position - attacker.position;
    final forward = delta.x * attacker.scale.x;
    final reach = attacker.height * 0.82 + target.width * 0.2;
    if (forward >= -target.width * 0.15 &&
        forward <= reach &&
        delta.y.abs() <= attacker.height * 0.4) {
      target.takeDamage(damage);
    }
  }

  void stopMovement({bool keepBattleAudio = false}) {
    if (!_ready) return;
    joystick.onDragStop();
    joystick.update(0);
    for (final fighter in fighters) {
      fighter.isMoving = false;
      fighter.cancelAttack();
    }
    unawaited(_swordSound.stop());
    unawaited(_enemySound.stop());
    unawaited(_defeatSound.stop());
    unawaited(_explosionSound.stop());
    if (!keepBattleAudio) {
      _ambiencePlaying = false;
      unawaited(_ambienceSound.stop());
    }
  }

  @override
  void onRemove() {
    disposeAudio();
    if (_ready) {
      _devilLaughSheet.image.dispose();
      _allySheet.image.dispose();
      _allyDamageSprite.image.dispose();
      _victorySheet?.image.dispose();
      _minionSheet?.image.dispose();
      _minionDamage?.image.dispose();
    }
    super.onRemove();
  }

  void disposeAudio() {
    unawaited(_explosionSound.dispose());
    unawaited(_swordSound.dispose());
    unawaited(_enemySound.dispose());
    unawaited(_defeatSound.dispose());
    unawaited(_ambienceSound.dispose());
  }

  void _keepPlayerOnScreen() => _keepFighterOnScreen(player);

  void _keepFighterOnScreen(KingdomFighter fighter) {
    final half = fighter.size / 2;
    if (!_enteringEnemies.contains(fighter)) {
      fighter.x = fighter.x.clamp(
        half.x + 8,
        math.max(half.x + 8, size.x - half.x - 8),
      );
    }
    fighter.y = fighter.y.clamp(
      half.y + 18,
      math.max(half.y + 18, size.y - half.y - 8),
    );
  }
}

class _GateArrival {
  _GateArrival(this.index, this.elapsed);
  final int index;
  double elapsed;
}

class AngelPlayer extends KingdomFighter {
  AngelPlayer(Sprite sheet)
    : super(
        sheet,
        _pose(
          Sprite(sheet.image.clone()),
          const Rect.fromLTRB(965, 620, 1340, 1045),
        ),
        isDevil: false,
      ) {
    _michaelIdle = _pose(sheet, const Rect.fromLTRB(60, 65, 515, 535));
    _michaelMoving = _pose(sheet, const Rect.fromLTRB(540, 45, 1035, 525));
    _michaelFallen = _pose(sheet, const Rect.fromLTRB(1855, 680, 2245, 1045));
    // Dedicated wind-up, slash and follow-through from Michaelfight.jpg.
    // Every player pose comes from this sheet, including hurt and ultimate.
    _michaelAttacks = [
      _pose(sheet, const Rect.fromLTRB(530, 1075, 915, 1530)),
      _pose(sheet, const Rect.fromLTRB(940, 1070, 1415, 1530)),
      // Start below the ultimate's glow in the row above.
      _pose(sheet, const Rect.fromLTRB(1420, 1090, 1855, 1530)),
    ];
    _ultimateFrames = [
      _pose(sheet, const Rect.fromLTRB(590, 580, 960, 1050)),
      _michaelAttacks.first,
      _pose(sheet, const Rect.fromLTRB(1405, 510, 1845, 1080)),
    ];
  }

  static const artAsset = 'michaelfight.png';
  static Sprite _pose(Sprite sheet, Rect crop) => Sprite(
    sheet.image,
    srcPosition: Vector2(
      crop.left / 2752 * sheet.image.width,
      crop.top / 1536 * sheet.image.height,
    ),
    srcSize: Vector2(
      crop.width / 2752 * sheet.image.width,
      crop.height / 1536 * sheet.image.height,
    ),
  );
  late final Sprite _michaelIdle;
  late final Sprite _michaelMoving;
  late final Sprite _michaelFallen;
  late final List<Sprite> _michaelAttacks;
  late final List<Sprite> _ultimateFrames;
  VoidCallback? onUltimateStrike;
  static const ultimateDuration = 1.4;
  double _ultimateElapsed = ultimateDuration;
  bool get isUltimateActive =>
      !isDefeated && _ultimateElapsed < ultimateDuration;
  void startUltimate() {
    cancelAttack();
    isMoving = false;
    _ultimateElapsed = 0;
  }

  void cancelUltimate() => _ultimateElapsed = ultimateDuration;
  @override
  bool startAttack() => !isUltimateActive && super.startAttack();
  @override
  void update(double dt) {
    super.update(dt);
    final before = _ultimateElapsed;
    _ultimateElapsed = math.min(ultimateDuration, _ultimateElapsed + dt);
    if (!isDefeated && before < 0.45 && _ultimateElapsed >= 0.45) {
      onUltimateStrike?.call();
    }
  }

  @override
  Sprite get currentSprite =>
      victorySprite ??
      (isDefeated
          ? (isHurt ? damageSprite : _michaelFallen)
          : isUltimateActive
          ? _ultimateFrames[_ultimateElapsed < 0.3
                ? 0
                : _ultimateElapsed < 0.65
                ? 1
                : 2]
          : isHurt
          ? damageSprite
          : isAttacking
          ? _michaelAttacks[attackProgress < 0.22
                ? 0
                : attackProgress < 0.58
                ? 1
                : 2]
          : isMoving
          ? _michaelMoving
          : _michaelIdle);

  // Keep a consistent source-pixel scale for raised swords and taller effects.
  @override
  double get spriteHeightMultiplier => victorySprite != null
      ? 1.25
      : currentSprite.srcSize.y / _michaelIdle.srcSize.y;
  @override
  bool get rotateWhenDefeated => false;

  @override
  void clipSprite(
    Canvas canvas,
    Sprite sprite,
    Vector2 feet,
    Vector2 drawSize,
  ) {
    if (!identical(sprite, _michaelMoving)) return;
    // The neighboring guard pose's flaming sword enters the bottom-right
    // corner of Michael's flight crop. Keep his own blade above this notch.
    final left = feet.x - drawSize.x / 2;
    final top = feet.y - drawSize.y;
    final notchX = left + drawSize.x * (980 - 540) / 495;
    final notchY = top + drawSize.y * (340 - 45) / 480;
    canvas.clipPath(
      Path()..addPolygon([
        Offset(left, top),
        Offset(left + drawSize.x, top),
        Offset(left + drawSize.x, notchY),
        Offset(notchX, notchY),
        Offset(notchX, feet.y),
        Offset(left, feet.y),
      ], true),
    );
  }

  @override
  void render(Canvas canvas) {
    if (isUltimateActive) {
      final t = _ultimateElapsed / ultimateDuration;
      final alpha = math.sin(t * math.pi);
      final center = Offset(width / 2, height * 0.65);
      final radius = height * 2 * t;
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = Color.fromRGBO(255, 213, 95, alpha * 0.12),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = Color.fromRGBO(255, 235, 156, alpha * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4 + t;
        final p =
            center + Offset(math.cos(angle), math.sin(angle)) * radius * 0.65;
        final paint = Paint()
          ..color = Color.fromRGBO(160, 255, 186, alpha)
          ..strokeWidth = 3;
        canvas.drawLine(p - const Offset(5, 0), p + const Offset(5, 0), paint);
        canvas.drawLine(p - const Offset(0, 5), p + const Offset(0, 5), paint);
      }
    }
    super.render(canvas);
  }

  static const attackDuration = KingdomFighter.attackDuration;
}

class DevilEnemy extends KingdomFighter {
  DevilEnemy(super.sheet, super.damageSprite) : super(isDevil: true);

  List<Sprite>? _laughFrames;
  double _laughElapsed = 0;
  bool get isLaughing => _laughFrames != null && !isDefeated;

  void startLaughing(List<Sprite> frames) {
    cancelAttack();
    isMoving = false;
    _laughFrames = frames;
    _laughElapsed = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isLaughing) _laughElapsed += dt;
  }

  @override
  Sprite get currentSprite => isLaughing
      ? _laughFrames![const [0, 1, 2, 1, 3, 1][(_laughElapsed / 0.16).floor() %
            6]]
      : super.currentSprite;

  @override
  void restoreHealth() {
    _laughFrames = null;
    _laughElapsed = 0;
    super.restoreHealth();
  }
}

class LuciferEnemy extends DevilEnemy {
  LuciferEnemy(Sprite sheet)
    : super(
        sheet,
        _crop(
          Sprite(sheet.image.clone()),
          const Rect.fromLTWH(480, 450, 205, 280),
        ),
      ) {
    idle = _crop(sheet, const Rect.fromLTWH(15, 35, 255, 295));
    moving = _crop(sheet, const Rect.fromLTWH(280, 110, 200, 215));
    attacks = [
      _crop(sheet, const Rect.fromLTWH(720, 30, 170, 310)),
      _crop(sheet, const Rect.fromLTWH(925, 30, 205, 315)),
    ];
    fallen = _crop(sheet, const Rect.fromLTWH(940, 485, 190, 245));
  }
  late final Sprite idle, moving, fallen;
  late final List<Sprite> attacks;
  static Sprite _crop(Sprite sheet, Rect r) => Sprite(
    sheet.image,
    srcPosition: Vector2(
      r.left / 1376 * sheet.image.width,
      r.top / 768 * sheet.image.height,
    ),
    srcSize: Vector2(
      r.width / 1376 * sheet.image.width,
      r.height / 768 * sheet.image.height,
    ),
  );
  @override
  Sprite get currentSprite => isDefeated
      ? fallen
      : isHurt
      ? damageSprite
      : isAttacking
      ? attacks[attackProgress < .42 ? 0 : 1]
      : isMoving
      ? moving
      : idle;
  @override
  bool get rotateWhenDefeated => false;
}

class BossHealthHud extends Component {
  BossHealthHud(this.level) : super(priority: 10000);
  final Level1 level;
  @override
  void render(Canvas canvas) {
    final stacked = level.width < 600;
    final barWidth = stacked ? level.width - 120 : (level.width - 152) / 2;
    void draw(
      KingdomFighter fighter,
      String name,
      double x,
      double y,
      Color color,
    ) {
      final rect = Rect.fromLTWH(x, y + 20, barWidth, 18);
      canvas.drawRect(
        rect.inflate(3),
        Paint()..color = const Color(0xFFEDCD88),
      );
      canvas.drawRect(rect, Paint()..color = const Color(0xFF281F2D));
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left,
          rect.top,
          rect.width * fighter.healthFraction,
          rect.height,
        ),
        Paint()..color = color,
      );
      TextPaint(
        style: const TextStyle(
          fontFamily: 'PixelifySans',
          fontSize: 15,
          color: Colors.white,
          shadows: [Shadow(color: Colors.black, blurRadius: 4)],
        ),
      ).render(
        canvas,
        '$name  ${fighter.health}/${fighter.healthLimit}',
        Vector2(x, y),
      );
    }

    draw(level.player, 'ST. MICHAEL', 60, 12, const Color(0xFF62DDB0));
    draw(
      level.enemy,
      'LUCIFER',
      stacked ? 60 : level.width / 2 + 16,
      stacked ? 62 : 12,
      const Color(0xFFDF5366),
    );
  }
}

class KingdomFighter extends PositionComponent {
  KingdomFighter(this._sheet, this.damageSprite, {required this.isDevil})
    : super(anchor: Anchor.center) {
    // Hand-fitted poses from the supplied irregular 2752x1536 sheet.
    // Coordinates use a 2048x1143 reference, scaled to the prepared texture.
    Sprite pose(Rect crop) => Sprite(
      _sheet.image,
      srcPosition: Vector2(
        crop.left / 2048 * _sheet.image.width,
        crop.top / 1143 * _sheet.image.height,
      ),
      srcSize: Vector2(
        crop.width / 2048 * _sheet.image.width,
        crop.height / 1143 * _sheet.image.height,
      ),
    );
    _idle = pose(const Rect.fromLTRB(48, 130, 416, 514));
    // Forward flight with swept-back wings, matching both movement references.
    _moving = pose(const Rect.fromLTRB(394, 92, 710, 508));
    _attackFrames = isDevil
        ? [
            _idle,
            pose(const Rect.fromLTRB(1060, 86, 1316, 518)),
            pose(const Rect.fromLTRB(1060, 86, 1316, 518)),
          ]
        : [
            pose(const Rect.fromLTRB(10, 545, 400, 1065)),
            pose(const Rect.fromLTRB(400, 545, 732, 1065)),
            pose(const Rect.fromLTRB(735, 545, 1095, 1065)),
          ];
  }

  final Sprite _sheet;
  final Sprite damageSprite;
  final bool isDevil;
  VoidCallback? onAttack;
  VoidCallback? onStrike;
  static const maxHealth = 100;
  int healthLimit = maxHealth;
  void setHealthLimit(int value) {
    healthLimit = value;
    restoreHealth();
  }

  List<Sprite>? victoryFrames;
  Sprite? get victorySprite => !isDefeated && victoryFrames != null
      ? victoryFrames![(_elapsed / .3).floor() % victoryFrames!.length]
      : null;
  int _health = maxHealth;
  int get health => _health;
  double get healthFraction => _health / healthLimit;
  bool get isDefeated => _health == 0;
  double _hurtTime = 0;
  bool get isHurt => _hurtTime > 0;
  late final Sprite _idle;
  late final Sprite _moving;
  late final List<Sprite> _attackFrames;
  final _paint = Paint()..filterQuality = FilterQuality.none;
  bool isMoving = false;
  double arrivalOpacity = 1;
  double _elapsed = 0;
  static const attackDuration = 0.42;
  static const hurtDuration = 0.3;
  double _attackElapsed = 1;
  double get swingDuration => isDevil ? 0.65 : attackDuration;
  bool get isAttacking => _attackElapsed < swingDuration;
  double get attackProgress => (_attackElapsed / swingDuration).clamp(0.0, 1.0);

  bool startAttack() {
    if (isAttacking || isDefeated || isHurt) return false;
    _attackElapsed = 0;
    onAttack?.call();
    return true;
  }

  void cancelAttack() => _attackElapsed = swingDuration;

  void takeDamage(int damage) {
    if (damage <= 0 || isDefeated) return;
    _health = math.max(0, _health - damage);
    _hurtTime = hurtDuration;
    isMoving = false;
    cancelAttack();
  }

  void restoreHealth() {
    _health = healthLimit;
    _hurtTime = 0;
    isMoving = false;
    cancelAttack();
  }

  void heal(int amount) {
    if (isDefeated || amount <= 0) return;
    _health = math.min(healthLimit, _health + amount);
    _hurtTime = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    _hurtTime = math.max(0, _hurtTime - dt);
    final before = attackProgress;
    _attackElapsed = math.min(swingDuration, _attackElapsed + dt);
    if (!isDefeated && before < 0.42 && attackProgress >= 0.42) {
      onStrike?.call();
    }
  }

  Sprite get currentSprite =>
      victorySprite ??
      (isHurt
          ? damageSprite
          : isAttacking
          ? _attackFrames[attackProgress < 0.22
                ? 0
                : attackProgress < 0.58
                ? 1
                : 2]
          : isMoving
          ? _moving
          : _idle);

  double get spriteHeightMultiplier => isAttacking && !isDevil ? 520 / 395 : 1;
  bool get rotateWhenDefeated => true;

  void clipSprite(
    Canvas canvas,
    Sprite sprite,
    Vector2 feet,
    Vector2 drawSize,
  ) {}

  @override
  void render(Canvas canvas) {
    if (arrivalOpacity <= 0) return;
    canvas.save();
    final fallen = isDefeated && !isHurt;
    if (fallen && rotateWhenDefeated) {
      canvas.translate(size.x / 2, size.y * 0.82);
      canvas.rotate(math.pi / 2);
      canvas.scale(0.8);
      canvas.translate(-size.x / 2, -size.y / 2);
    }
    final sprite = currentSprite;
    // All attack crops share a ground line; the raised sword has extra space.
    final height = (size.y - 6) * spriteHeightMultiplier;
    final drawSize = Vector2(
      height * sprite.srcSize.x / sprite.srcSize.y,
      height,
    );
    final feet = Vector2(
      size.x / 2,
      size.y - 3 + (isDefeated ? 0 : math.sin(_elapsed * 3) * 2),
    );
    _paint.color = Color.fromRGBO(
      255,
      255,
      255,
      (fallen ? 0.45 : 1) * arrivalOpacity,
    );
    canvas.save();
    clipSprite(canvas, sprite, feet, drawSize);
    if (identical(sprite, _idle)) {
      // Exclude the adjacent pose's wing in the upper-right corner only.
      final left = feet.x - drawSize.x / 2;
      final top = feet.y - drawSize.y;
      final notchX = left + drawSize.x * (392 - 48) / 368;
      final notchY = top + drawSize.y * 160 / 384;
      canvas.clipPath(
        Path()..addPolygon([
          Offset(left, top),
          Offset(notchX, top),
          Offset(notchX, notchY),
          Offset(left + drawSize.x, notchY),
          Offset(left + drawSize.x, feet.y),
          Offset(left, feet.y),
        ], true),
      );
    } else if (identical(sprite, _moving)) {
      // The standing pose's sword tip intrudes at the lower-left of this crop.
      // Keep the wide upper wing, but exclude that neighboring sword fragment.
      final left = feet.x - drawSize.x / 2;
      final top = feet.y - drawSize.y;
      final notchX = left + drawSize.x * (420 - 394) / 316;
      final notchY = top + drawSize.y * (310 - 92) / 416;
      canvas.clipPath(
        Path()..addPolygon([
          Offset(left, top),
          Offset(left + drawSize.x, top),
          Offset(left + drawSize.x, feet.y),
          Offset(notchX, feet.y),
          Offset(notchX, notchY),
          Offset(left, notchY),
        ], true),
      );
    }
    sprite.render(
      canvas,
      position: feet,
      size: drawSize,
      anchor: Anchor.bottomCenter,
      overridePaint: _paint,
    );
    canvas.restore();
    if (isAttacking) _renderSlash(canvas);
    canvas.restore();
  }

  void _renderSlash(Canvas canvas) {
    final t = ((attackProgress - 0.12) / 0.78).clamp(0.0, 1.0);
    if (t <= 0 || t >= 1) return;
    final opacity = math.sin(t * math.pi);
    final center = Offset(size.x * 0.55, size.y * 0.53);
    final radius = size.y * 0.72;
    final outer = Rect.fromCenter(
      center: center,
      width: radius * 2,
      height: radius * 1.65,
    );
    final inner = outer.deflate(size.y * 0.13 * opacity);
    final start = -1.65 + t * 0.7;
    final sweep = 1.9 + t * 0.65;
    final trail = Path()
      ..arcTo(outer, start, sweep, true)
      ..arcTo(inner, start + sweep, -sweep, false)
      ..close();
    canvas.drawPath(
      trail,
      Paint()
        ..color = Color.fromRGBO(255, isDevil ? 35 : 161, 42, opacity * 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawPath(
      trail,
      Paint()
        ..color = Color.fromRGBO(
          255,
          isDevil ? 80 : 225,
          isDevil ? 95 : 126,
          opacity * 0.95,
        ),
    );
    canvas.drawArc(
      outer,
      start,
      sweep,
      false,
      Paint()
        ..color = Color.fromRGBO(255, 255, 230, opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, size.y * 0.018)
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < 6; i++) {
      final angle = start + sweep * (i / 5);
      final distance = radius * (1 + t * 0.26);
      final spark =
          center + Offset(math.cos(angle), math.sin(angle) * 0.825) * distance;
      canvas.drawCircle(
        spark,
        size.y * 0.013 * (1 - t),
        Paint()..color = Color.fromRGBO(255, 241, 170, opacity),
      );
    }
  }

  @override
  void onRemove() {
    _sheet.image.dispose();
    damageSprite.image.dispose();
    super.onRemove();
  }
}

/// Drawn in level coordinates so facing left never reverses the health fill.
class FighterHealthBar extends Component {
  FighterHealthBar(this.fighter, this.color, {this.isPlayer = false});

  final KingdomFighter fighter;
  final Color color;
  final bool isPlayer;

  Rect get bounds => Rect.fromCenter(
    center: Offset(
      fighter.x,
      fighter.y - fighter.height / 2 - (isPlayer ? 13 : 9),
    ),
    width: isPlayer
        ? (fighter.height * 0.64).clamp(64.0, 88.0)
        : (fighter.height * 0.32).clamp(28.0, 44.0),
    height: isPlayer ? 10 : 5,
  );

  @override
  void render(Canvas canvas) {
    if (fighter.arrivalOpacity < 1) return;
    final rect = bounds;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(1.5), const Radius.circular(3)),
      Paint()..color = const Color(0xE6191924),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(1.5)),
      Paint()..color = const Color(0xFF543C49),
    );
    if (fighter.health > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            rect.left,
            rect.top,
            rect.width * fighter.healthFraction,
            rect.height,
          ),
          const Radius.circular(1.5),
        ),
        Paint()..color = color,
      );
    }
  }
}

class KingdomButton extends PositionComponent with TapCallbacks {
  KingdomButton({
    required this.label,
    required this.onPressed,
    this.circular = false,
  }) : super(
         size: circular ? Vector2.all(108) : Vector2(156, 42),
         anchor: Anchor.center,
       );

  String label;
  bool enabled = true;
  TextComponent? _labelText;
  final VoidCallback onPressed;
  final bool circular;

  @override
  Future<void> onLoad() async {
    await add(
      _labelText = TextComponent(
        text: label,
        anchor: Anchor.center,
        position: Vector2(size.x / 2, circular ? 80 : size.y / 2),
        textRenderer: TextPaint(
          style: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFFFFE6B7),
          ),
        ),
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    _labelText?.text = label;
  }

  @override
  void render(Canvas canvas) {
    final rect = RRect.fromRectAndRadius(
      size.toRect(),
      Radius.circular(circular ? 54 : 10),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = enabled ? const Color(0xBD30263E) : const Color(0xDD252530),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xCCFFE6B7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    if (circular) {
      final sword = Paint()
        ..color = const Color(0xFFFFE6B7)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(40, 57), const Offset(70, 27), sword);
      canvas.drawLine(const Offset(37, 45), const Offset(51, 59), sword);
      canvas.drawLine(
        const Offset(35, 62),
        const Offset(43, 54),
        sword..color = const Color(0xFFE9AC52),
      );
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (enabled) {
      UiClickSound.play();
      onPressed();
    }
  }
}
