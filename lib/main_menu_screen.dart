import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'keyed_art.dart';
import 'story_screen.dart';
import 'story_chapter.dart';
import 'almanac_screen.dart';
import 'menu_music.dart';
import 'ui_click_sound.dart';

const _gold = Color(0xFFE7C78D);
const _ink = Color(0xFF101B32);

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key, this.music});
  final MenuMusic? music;

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with WidgetsBindingObserver {
  late final MenuMusic _music;
  bool _muted = false;
  bool _inStory = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    _music = widget.music ?? MenuMusic();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _tryMusic();
  }

  void _tryMusic() {
    if (!_muted && !_inStory && _foreground) unawaited(_music.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      _tryMusic();
    } else {
      unawaited(_music.stop());
    }
  }

  Future<void> _openStory([StoryChapter? chapter]) async {
    if (_inStory) return;
    _inStory = true;
    // Navigation must never depend on audio preparation or browser autoplay.
    unawaited(_music.stop());
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => StoryScreen(chapter: chapter)),
    );
    if (!mounted) return;
    _inStory = false;
    _tryMusic();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_music.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _tryMusic(),
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, bounds) {
            final wide = bounds.maxWidth >= 900;
            final compact = bounds.maxHeight < 500;
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  left: wide ? bounds.maxWidth * 0.22 : 0,
                  bottom: wide ? 0 : bounds.maxHeight * (compact ? 0.28 : 0.54),
                  child: const HeavenBackdrop(),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: wide ? Alignment.centerLeft : Alignment.topCenter,
                      end: wide
                          ? Alignment.centerRight
                          : Alignment.bottomCenter,
                      colors: wide
                          ? const [
                              _ink,
                              _ink,
                              Color(0xE6101B32),
                              Color(0x18101B32),
                              Color(0x00101B32),
                            ]
                          : const [
                              Color(0x15101B32),
                              Color(0x55101B32),
                              _ink,
                              _ink,
                            ],
                      stops: wide
                          ? const [0, 0.2, 0.34, 0.59, 1]
                          : compact
                          ? const [0, 0.32, 0.66, 1]
                          : const [0, 0.16, 0.46, 1],
                    ),
                  ),
                ),
                // A restrained gold frame gives the artwork a game-cover finish.
                Positioned.fill(
                  child: IgnorePointer(
                    child: Padding(
                      padding: EdgeInsets.all(wide ? 24 : 10),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: _gold.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, safe) => SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 64 : 28,
                        vertical: compact ? 16 : 32,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0,
                            safe.maxHeight - (compact ? 32 : 64),
                          ),
                        ),
                        child: Align(
                          alignment: wide
                              ? Alignment.centerLeft
                              : Alignment.bottomCenter,
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: wide || compact ? 0 : safe.maxHeight * 0.14,
                            ),
                            child: SizedBox(
                              width: wide
                                  ? math.min(420, bounds.maxWidth * 0.34)
                                  : 380,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: wide
                                    ? CrossAxisAlignment.start
                                    : CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    'IN THE BEGINNING',
                                    textAlign: wide
                                        ? TextAlign.left
                                        : TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      color: _gold,
                                      fontSize: 11,
                                      letterSpacing: 3,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'OLD TESTAMENT',
                                    textAlign: wide
                                        ? TextAlign.left
                                        : TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'serif',
                                      fontSize: compact
                                          ? 30
                                          : wide
                                          ? 58
                                          : 40,
                                      height: 1.05,
                                      letterSpacing: 2,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFFFFF0CF),
                                      shadows: const [
                                        Shadow(
                                          color: Color(0x99000000),
                                          blurRadius: 16,
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Container(width: 56, height: 2, color: _gold),
                                  const SizedBox(height: 18),
                                  Text(
                                    'Isang paglalakbay sa Lumang Tipan',
                                    textAlign: wide
                                        ? TextAlign.left
                                        : TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.6,
                                      color: Color(0xFFC5CBD5),
                                    ),
                                  ),
                                  SizedBox(height: compact ? 20 : 32),
                                  SizedBox(
                                    width: 260,
                                    child: FilledButton.icon(
                                      onPressed: UiClickSound.wrap(
                                        () => _openStory(),
                                      ),
                                      icon: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 28,
                                      ),
                                      label: const Text('Play'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _gold,
                                        foregroundColor: _ink,
                                        minimumSize: const Size(0, 58),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 16,
                                        ),
                                        textStyle: const TextStyle(
                                          fontFamily: 'Roboto',
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 2,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        side: const BorderSide(
                                          color: Color(0xFFFFE7B8),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: 260,
                                    child: OutlinedButton.icon(
                                      key: const ValueKey('open-almanac'),
                                      onPressed: UiClickSound.wrap(
                                        () => Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                const AlmanacScreen(),
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(Icons.menu_book),
                                      label: const Text('Almanac'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _gold,
                                        minimumSize: const Size(0, 50),
                                        side: const BorderSide(color: _gold),
                                        textStyle: const TextStyle(
                                          fontFamily: 'PixelifySans',
                                          fontSize: 20,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  const Text(
                                    'Bible Stories',
                                    style: TextStyle(
                                      fontFamily: 'PixelifySans',
                                      fontSize: 22,
                                      color: Color(0xFFFFF0CF),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final columns =
                                          constraints.maxWidth >= 440 ? 4 : 2;
                                      return Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final chapter
                                              in StoryChapter.values)
                                            SizedBox(
                                              width:
                                                  (constraints.maxWidth -
                                                      8 * (columns - 1)) /
                                                  columns,
                                              child: OutlinedButton(
                                                key: ValueKey(
                                                  'chapter-${chapter.name}',
                                                ),
                                                onPressed: UiClickSound.wrap(
                                                  () => _openStory(chapter),
                                                ),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: const Color(
                                                    0xFFFFF0CF,
                                                  ),
                                                  backgroundColor: const Color(
                                                    0xC9101B32,
                                                  ),
                                                  side: const BorderSide(
                                                    color: _gold,
                                                    width: 1.5,
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          3,
                                                        ),
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 4,
                                                        vertical: 12,
                                                      ),
                                                  minimumSize: const Size(
                                                    0,
                                                    74,
                                                  ),
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .auto_stories_outlined,
                                                      size: 22,
                                                    ),
                                                    const SizedBox(height: 6),
                                                    FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: Text(
                                                        chapter.label,
                                                        maxLines: 1,
                                                        style: const TextStyle(
                                                          fontFamily:
                                                              'PixelifySans',
                                                          fontSize: 17,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: SafeArea(
                    child: IconButton.filledTonal(
                      key: const ValueKey('menu-music'),
                      tooltip: _muted
                          ? 'Turn on menu music'
                          : 'Mute menu music',
                      onPressed: () {
                        UiClickSound.play();
                        setState(() => _muted = !_muted);
                        if (_muted) {
                          unawaited(_music.stop());
                        } else {
                          _tryMusic();
                        }
                      },
                      icon: Icon(_muted ? Icons.volume_off : Icons.volume_up),
                      style: IconButton.styleFrom(
                        foregroundColor: _gold,
                        backgroundColor: _ink.withValues(alpha: .8),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Both artwork and dove share the same cover transform on every screen size.
class HeavenBackdrop extends StatelessWidget {
  const HeavenBackdrop({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 1678,
          height: 937,
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/God-background.png',
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.none,
                  excludeFromSemantics: true,
                ),
              ),
              const Positioned(
                left: 1678 * 0.43,
                top: 937 * 0.08,
                width: 1678 * 0.14,
                height: 937 * 0.29,
                child: HolySpiritEmblem(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Display one fixed pose from the supplied 4x2 dove sheet.
class HolySpiritEmblem extends StatefulWidget {
  const HolySpiritEmblem({super.key});

  @override
  State<HolySpiritEmblem> createState() => _HolySpiritEmblemState();
}

class _HolySpiritEmblemState extends State<HolySpiritEmblem> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final sprite = await loadKeyedArt('holyspirit.png');
    if (!mounted) {
      sprite.image.dispose();
      return;
    }
    setState(() => _image = sprite.image);
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 116,
      height: 118,
      child: CustomPaint(painter: _DovePainter(_image)),
    ),
  );
}

class _DovePainter extends CustomPainter {
  _DovePainter(this.image);
  final ui.Image? image;

  @override
  void paint(Canvas canvas, Size size) {
    final sheet = image;
    if (sheet == null) return;
    const frame = 2; // Wings spread, held still.
    final width = sheet.width / 4;
    final height = sheet.height / 2;
    final source = Rect.fromLTWH(
      (frame % 4) * width,
      (frame ~/ 4) * height,
      width,
      height,
    );
    canvas.drawImageRect(
      sheet,
      source,
      Rect.fromLTWH(0, 0, size.width, size.height - 8),
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(_DovePainter oldDelegate) => oldDelegate.image != image;
}
