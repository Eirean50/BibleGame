import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';

import 'story_dialogue_panel.dart';
import 'dialogue_safe_area.dart';

/// Full-screen input surface; children render the scene and the RPG dialogue.
abstract class NarratedScene extends PositionComponent with TapCallbacks {
  NarratedScene({
    required this.script,
    required this.onFinished,
    this.onTextIndexChanged,
    required this.heading,
    required this.endHint,
  }) : assert(script.isNotEmpty);
  final List<String> script;
  final String heading;
  final String endHint;
  bool get canFinish => true;
  bool get canAdvance => true;
  bool get isNarrationVisible => true;
  String get waitingHint => 'REVEALING THE GARDEN...';

  final VoidCallback onFinished;
  final ValueChanged<int>? onTextIndexChanged;
  static const secondsPerCharacter = 0.035;
  static const _ink = Color(0xFF6B4025);
  PositionComponent get backdrop;
  final dialoguePanel = StoryDialoguePanel();
  late final _label = TextComponent(
    text: heading,
    textRenderer: TextPaint(
      style: const TextStyle(
        fontFamily: 'PixelifySans',
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: _ink,
      ),
    ),
    priority: 12,
  );
  final _hint = TextComponent(
    text: 'TAP TO REVEAL',
    textRenderer: TextPaint(
      style: const TextStyle(
        fontFamily: 'PixelifySans',
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: _ink,
      ),
    ),
    priority: 12,
  );
  late final TextBoxComponent<TextPaint> dialogue;
  int _textIndex = 0;
  bool _ready = false;
  bool _finished = false;

  int get textIndex => _textIndex;
  bool get isTyping => _ready && isNarrationVisible && !dialogue.finished;
  bool get isFinished => _finished;

  @override
  Future<void> onLoad() async {
    dialogue = TextBoxComponent<TextPaint>(
      text: script.first,
      size: Vector2(280, 100),
      textRenderer: _textPaint(17),
      boxConfig: const TextBoxConfig(
        maxWidth: 280,
        margins: EdgeInsets.zero,
        timePerChar: secondsPerCharacter,
      ),
      onComplete: refreshHint,
      priority: 12,
    );
    await addAll([backdrop, dialoguePanel, _label, dialogue, _hint]);
    _ready = true;
    _layout();
    onTextChanged();
  }

  TextPaint _textPaint(double fontSize) => TextPaint(
    style: TextStyle(
      fontFamily: 'PixelifySans',
      fontSize: fontSize,
      height: 1.12,
      color: const Color(0xFF302015),
    ),
  );

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size.setFrom(size);
    _layout();
  }

  void refreshSceneLayout() => _layout();

  @override
  void updateTree(double dt) {
    final showNarration = isNarrationVisible;
    update(dt);
    // Keep the line at its first character until the cinematic has finished.
    for (final child in children) {
      if (!showNarration && identical(child, dialogue)) continue;
      child.updateTree(dt);
    }
  }

  @override
  void renderTree(Canvas canvas) {
    if (isNarrationVisible) {
      super.renderTree(canvas);
    } else {
      backdrop.renderTree(canvas);
    }
  }

  void _layout() {
    if (!_ready || size.x <= 0 || size.y <= 0) return;
    final panelWidth = math.min(size.x - 24, 1160.0);
    final padding = size.x < 500 ? 20.0 : 26.0;
    final textWidth = math.max(1.0, panelWidth - padding * 2);
    // Only the viewport controls the window geometry. Every verse, including
    // short lines, reserves the same space for the foreground action.
    final panelHeight = math.min(
      size.y - 24,
      size.x < 500
          ? (size.y * .44).clamp(180.0, 280.0)
          : (size.y * .28).clamp(144.0, 220.0),
    );
    final textHeight = math.max(1.0, panelHeight - 64);
    var fontSize = size.x < 500
        ? 20.0
        : size.x < 700
        ? 20.0
        : size.x < 1400
        ? 24.0
        : 28.0;
    double measureLine(String line) {
      final painter = _textPaint(fontSize).toTextPainter(line);
      painter.layout(maxWidth: textWidth);
      final metrics = painter.computeLineMetrics();
      final height = metrics.isEmpty
          ? 0.0
          : metrics.first.height * metrics.length;
      painter.dispose();
      return height.ceilToDouble();
    }

    while (measureLine(script[_textIndex]) > textHeight && fontSize > 8) {
      fontSize -= 1;
    }
    // Fixed bounds avoid async TextBox rasterization restoring an older size.
    dialogue.size.setValues(textWidth, textHeight);
    dialogue.textRenderer = _textPaint(fontSize);
    dialogue.boxConfig = dialogue.boxConfig.copyWith(maxWidth: textWidth);
    final left = (size.x - panelWidth) / 2;
    final top = size.y - panelHeight - 12;
    dialoguePanel
      ..position.setValues(left, top)
      ..size.setValues(panelWidth, panelHeight);
    _label.position.setValues(left + padding, top + 12);
    dialogue.position.setValues(left + padding, top + 30);
    _hint.position.setValues(left + padding, top + panelHeight - 25);
    // The dialogue floats over the image; no separate black footer region.
    backdrop.size.setFrom(size);
    if (backdrop case final DialogueSafeArea stage) {
      stage.dialogueInset = panelHeight + 24;
    }
  }

  @override
  void onTapUp(TapUpEvent event) => advance();

  /// First tap reveals the line; a separate tap advances, including the last.
  void advance() {
    if (!_ready || _finished || !isNarrationVisible) return;
    if (isTyping) {
      dialogue.skip();
      refreshHint();
      return;
    }
    if (!canAdvance) return;
    if (_textIndex == script.length - 1) {
      finishCutscene();
      return;
    }
    _textIndex++;
    dialogue.resetAnimation();
    // skip() sets timePerChar to zero: restore it for every new line.
    dialogue.text = script[_textIndex];
    dialogue.boxConfig = dialogue.boxConfig.copyWith(
      timePerChar: secondsPerCharacter,
    );
    _layout();
    onTextChanged();
    refreshHint();
  }

  void refreshHint() {
    _hint.text = isTyping
        ? 'TAP TO REVEAL'
        : !canAdvance
        ? waitingHint
        : _textIndex == script.length - 1
        ? (canFinish ? endHint : waitingHint)
        : 'TAP TO CONTINUE >';
  }

  void onTextChanged() => onTextIndexChanged?.call(_textIndex);

  /// Idempotent: rapid taps cannot open multiple story routes.
  void finishCutscene() {
    if (!_ready ||
        _finished ||
        !canAdvance ||
        !canFinish ||
        isTyping ||
        _textIndex != script.length - 1) {
      return;
    }
    _finished = true;
    onFinished();
  }
}
