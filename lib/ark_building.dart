import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart' show ValueChanged;

import 'dialogue_safe_area.dart';
import 'keyed_art.dart';
import 'narrated_scene.dart';

const arkInstructions = [
  'So make yourself an ark of cypress wood; make rooms in it and coat it with pitch inside and out.',
  'This is how you are to build it: The ark is to be three hundred cubits long, fifty cubits wide and thirty cubits high.',
  'Make a roof for it, leaving below the roof an opening one cubit high all around. Put a door in the side of the ark and make lower, middle and upper decks.',
];

class ArkBuilding extends NarratedScene {
  ArkBuilding({this.onContinue, this.onPrepareNext, this.onDepartureFade})
    : super(
        script: arkInstructions,
        onFinished: () {},
        heading: 'GENESIS / BUILDING THE ARK',
        endHint: 'TAP TO VIEW THE ARK >',
      );

  final VoidCallback? onContinue;
  final VoidCallback? onPrepareNext;
  final ValueChanged<double>? onDepartureFade;
  static const departureHold = 2.5;
  static const departureFade = 2.5;
  double _departure = 0;
  bool _preparedNext = false;
  bool _continued = false;
  double get departureOpacity {
    final t = ((_departure - departureHold) / departureFade).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  void updateTree(double dt) {
    final wasComplete = backdrop.complete;
    super.updateTree(dt);
    if (onContinue == null || !_instructionsRead || !backdrop.complete) return;
    if (!_preparedNext) {
      _preparedNext = true;
      onPrepareNext?.call();
    }
    if (!wasComplete || _continued) return;
    _departure += math.max(0, dt);
    onDepartureFade?.call(departureOpacity);
    if (_departure >= departureHold + departureFade && !_continued) {
      _continued = true;
      onContinue!();
    }
  }

  @override
  final ArkBuildingBackdrop backdrop = ArkBuildingBackdrop();
  @override
  bool get isNarrationVisible => !_instructionsRead;
  bool _instructionsRead = false;

  @override
  void onTextChanged() {
    backdrop.workType = textIndex;
    if (textIndex >= 1) backdrop.beginBuilding();
    super.onTextChanged();
  }

  @override
  void finishCutscene() {
    if (isTyping || textIndex != script.length - 1 || _instructionsRead) return;
    _instructionsRead = true;
    backdrop.expandView();
  }

  @override
  void renderTree(Canvas canvas) {
    super.renderTree(canvas);
    if (backdrop.elapsed < 1.5) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(0, 0, 0, 1 - backdrop.elapsed / 1.5),
      );
    }
    if (departureOpacity > 0) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = Color.fromRGBO(0, 0, 0, departureOpacity),
      );
    }
  }
}

class ArkBuildingBackdrop extends PositionComponent with DialogueSafeArea {
  static const stageDuration = 3.5;
  static const constructionDuration = stageDuration * 8;
  double elapsed = 0;
  double _buildElapsed = -1;
  double _viewElapsed = -1;
  int _workType = 0;
  int get workType => _workType;
  set workType(int value) {
    if (_workType != value) _workTime = 0;
    _workType = value;
  }

  double _workTime = 0;
  int get _workCycle =>
      building ? (stageIndex < 4 ? 0 : 1) : (workType == 1 ? 1 : 0);
  double _smooth(double t) => t * t * (3 - 2 * t);
  bool get building => _buildElapsed >= 0;
  bool get complete => _buildElapsed >= constructionDuration;
  int get stageIndex =>
      math.min(7, (_buildElapsed / stageDuration).floor().clamp(0, 7));
  double get stageBlend => stageIndex == 7
      ? 0
      : _smooth(
          ((_buildElapsed % stageDuration - (stageDuration - .8)) / .8).clamp(
            0.0,
            1.0,
          ),
        );
  double get expansion =>
      building ? _smooth((_buildElapsed / 2).clamp(0.0, 1.0)) : 0;
  double get _yardHeight {
    final reveal = _smooth((_viewElapsed / 2).clamp(0.0, 1.0));
    return actionHeight + (size.y - actionHeight) * reveal;
  }

  Rect get arkBounds {
    final h = math.min(_yardHeight * .90, size.x * .94 * 472 / 420);
    final w = h * 420 / 472;
    return Rect.fromLTWH((size.x - w) / 2, _yardHeight * .94 - h, w, h);
  }

  Sprite? _yard;
  Sprite? _plain;
  Sprite? _workerSheet;
  Sprite? _arkSheet;
  final _workers = <Sprite>[];
  final _stages = <Sprite>[];
  bool _disposed = false;

  void beginBuilding() {
    if (!building) {
      _buildElapsed = 0;
      _workTime = 0;
    }
  }

  // Keep the construction clear of the dialogue until the player finishes it.
  void expandView() {
    if (_viewElapsed < 0) _viewElapsed = 0;
  }

  @override
  Future<void> onLoad() async {
    _yard = await loadKeyedArt('noahhouse.png');
    final plain = await Sprite.load('plainbg.png');
    _plain = Sprite(plain.image.clone());
    _workerSheet = await loadKeyedArt('build-noah-clean.png');
    _arkSheet = await loadKeyedArt('ark-clean.png');
    void split(Sprite sheet, int columns, List<Sprite> frames) {
      final w = sheet.image.width / columns;
      final h = sheet.image.height / 2;
      for (var i = 0; i < columns * 2; i++) {
        frames.add(
          Sprite(
            sheet.image,
            srcPosition: Vector2(i % columns * w, i ~/ columns * h),
            srcSize: Vector2(w, h),
          ),
        );
      }
    }

    // The worker poses are offset inside the original sheet; use their actual
    // positions so hammer handles and the ends of the timber stay visible.
    final workerImage = _workerSheet!.image;
    for (var i = 0; i < 9; i++) {
      const origins = [60.0, 335.0, 610.0, 875.0, 1140.0, 1399.0];
      final x = origins[i % 6];
      const w = 280.0;
      _workers.add(
        Sprite(
          workerImage,
          srcPosition: Vector2(
            x / 1679 * workerImage.width,
            i < 6 ? 0 : workerImage.height / 2,
          ),
          srcSize: Vector2(
            w / 1679 * workerImage.width,
            workerImage.height / 2,
          ),
        ),
      );
    }
    split(_arkSheet!, 4, _stages);
  }

  @override
  void update(double dt) {
    final step = math.max(0.0, dt);
    final previousWork = _workCycle;
    elapsed += step;
    if (_viewElapsed >= 0) _viewElapsed = math.min(2, _viewElapsed + step);
    if (building) {
      _buildElapsed = math.min(constructionDuration, _buildElapsed + step);
    }
    _workTime = previousWork == _workCycle ? _workTime + step : 0;
  }

  @override
  void render(Canvas canvas) {
    if (_disposed || _yard == null || _workers.isEmpty) return;
    final viewport = Offset.zero & size.toSize();
    final image = _yard!.image;
    final grass = Rect.fromLTWH(
      image.width * .37,
      image.height * .87,
      image.width * .38,
      image.height * .055,
    );
    final foreground = Rect.fromLTRB(0, _yardHeight, size.x, size.y);
    if (foreground.height > 0) {
      final fitted = applyBoxFit(BoxFit.cover, grass.size, foreground.size);
      canvas.drawImageRect(
        image,
        Alignment.center.inscribe(fitted.source, grass),
        foreground,
        Paint()..filterQuality = FilterQuality.none,
      );
    }
    final scenery = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height * .915,
    );
    final yardRect = Rect.fromLTWH(0, 0, size.x, _yardHeight);
    final fit = applyBoxFit(BoxFit.cover, scenery.size, size.toSize());
    canvas.drawImageRect(
      image,
      const Alignment(-.4, 0).inscribe(fit.source, scenery),
      yardRect,
      Paint()..filterQuality = FilterQuality.none,
    );

    if (building && _plain != null) {
      final source = _plain!.src;
      final fitted = applyBoxFit(BoxFit.cover, source.size, size.toSize());
      final plainPaint = Paint()
        ..filterQuality = FilterQuality.none
        ..color = Color.fromRGBO(255, 255, 255, expansion);
      if (foreground.height > 0) {
        final ground = Rect.fromLTWH(
          source.left,
          source.bottom - source.height * .05,
          source.width,
          source.height * .05,
        );
        final groundFit = applyBoxFit(
          BoxFit.cover,
          ground.size,
          foreground.size,
        );
        canvas.drawImageRect(
          _plain!.image,
          Alignment.center.inscribe(groundFit.source, ground),
          foreground,
          plainPaint,
        );
      }
      canvas.drawImageRect(
        _plain!.image,
        Alignment.center.inscribe(fitted.source, source),
        yardRect,
        plainPaint,
      );
    }

    if (building) {
      final bounds = arkBounds;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(bounds.center.dx, bounds.bottom - 8),
          width: bounds.width * .9,
          height: bounds.height * .09,
        ),
        Paint()..color = const Color(0x400F1710),
      );
      void drawStage(int index, double alpha) {
        if (alpha <= 0) return;
        _stages[index].render(
          canvas,
          position: Vector2(bounds.left, bounds.top),
          size: Vector2(bounds.width, bounds.height),
          overridePaint: Paint()
            ..filterQuality = FilterQuality.none
            ..color = Color.fromRGBO(255, 255, 255, alpha),
        );
      }

      // Hold each real construction pose, then gently blend the new woodwork in.
      drawStage(stageIndex, 1 - stageBlend);
      if (stageIndex < 7) drawStage(stageIndex + 1, stageBlend);
    }
    final closeHeight = math.min(actionHeight * .68, size.x * .70);
    final farHeight = math.min(_yardHeight * .27, size.x * .28);
    final workerHeight = closeHeight + (farHeight - closeHeight) * expansion;
    final farX = math.max(
      workerHeight * .32,
      arkBounds.left + arkBounds.width * .06,
    );
    final workerX = size.x * .49 + (farX - size.x * .49) * expansion;
    final workerWidth =
        workerHeight * _workers.first.srcSize.x / _workers.first.srcSize.y;
    final workerBounds = Rect.fromLTWH(
      workerX - workerWidth / 2,
      _yardHeight * (.93 + .04 * expansion) - workerHeight,
      workerWidth,
      workerHeight,
    );
    // Ping-pong sawing avoids the jump from the last stroke to the first.
    final cycle = _workCycle == 1
        ? const [6, 7, 8, 7]
        : const [0, 1, 2, 3, 4, 5];
    final phase = _workTime / (_workCycle == 1 ? .20 : .18);
    final index = phase.floor() % cycle.length;
    // Keep most of each pixel-art pose crisp; interpolate only near the next
    // frame so the face and saw do not look doubled throughout the stroke.
    final blend = _smooth(((phase - phase.floor() - .75) * 4).clamp(0.0, 1.0));
    // Add the weighted poses in one layer, so Noah stays opaque between frames.
    canvas.saveLayer(workerBounds.inflate(1), Paint());
    _renderWorkerPose(
      canvas,
      complete ? 4 : cycle[index],
      workerBounds,
      complete ? 1 : 1 - blend,
    );
    if (!complete) {
      _renderWorkerPose(
        canvas,
        cycle[(index + 1) % cycle.length],
        workerBounds,
        blend,
      );
    }
    canvas.restore();
    // A subtle arrival fade softens the switch from the instruction shot.
    if (building && _buildElapsed < .5) {
      canvas.drawRect(
        viewport,
        Paint()..color = Color.fromRGBO(0, 0, 0, (.5 - _buildElapsed) * .3),
      );
    }
  }

  void _renderWorkerPose(
    Canvas canvas,
    int frame,
    Rect bounds,
    double opacity,
  ) {
    if (opacity <= 0) return;
    canvas.save();
    if (frame == 8) {
      // The neighboring carrying pose overlaps this cell's upper-right corner.
      // Exclude only that empty sky pocket; keep Noah, the saw and bench intact.
      final strayTimber = Rect.fromLTWH(
        bounds.left + bounds.width * 210 / 280,
        bounds.top,
        bounds.width * 70 / 280,
        bounds.height * 235 / (937 / 2),
      );
      canvas.clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(bounds)
          ..addRect(strayTimber),
      );
    }
    _workers[frame].render(
      canvas,
      position: Vector2(bounds.left, bounds.top),
      size: Vector2(bounds.width, bounds.height),
      overridePaint: Paint()
        ..filterQuality = FilterQuality.none
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(255, 255, 255, opacity),
    );
    canvas.restore();
  }

  void disposeArt() {
    if (_disposed) return;
    _disposed = true;
    _yard?.image.dispose();
    _plain?.image.dispose();
    _workerSheet?.image.dispose();
    _arkSheet?.image.dispose();
  }

  @override
  void onRemove() {
    disposeArt();
    super.onRemove();
  }
}
