import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'character_almanac.dart';
import 'ui_click_sound.dart';

const _paper = Color(0xFFF3D7A3),
    _ink = Color(0xFF392819),
    _wood = Color(0xFF70472B),
    _gold = Color(0xFFE2B967),
    _forest = Color(0xFF233D35);

class AlmanacScreen extends StatefulWidget {
  const AlmanacScreen({super.key});
  @override
  State<AlmanacScreen> createState() => _AlmanacScreenState();
}

class _AlmanacScreenState extends State<AlmanacScreen> {
  String _category = 'All';
  AlmanacCharacter _selected = almanacCharacters.first;
  final _pageScroll = ScrollController();
  final _detailKey = GlobalKey();
  List<AlmanacCharacter> get _entries => almanacCharacters
      .where((c) => _category == 'All' || c.chapter == _category)
      .toList();

  void _select(AlmanacCharacter entry, bool narrow) {
    setState(() => _selected = entry);
    if (narrow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _detailKey.currentContext != null) {
          Scrollable.ensureVisible(
            _detailKey.currentContext!,
            duration: const Duration(milliseconds: 280),
            alignment: 0,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _pageScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      textTheme: Theme.of(context).textTheme.apply(fontFamily: 'PixelifySans'),
    ),
    child: CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: _forest,
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF39584A), Color(0xFF111F22)],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final narrow = bounds.maxWidth < 720;
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1380),
                      child: Padding(
                        padding: EdgeInsets.all(narrow ? 12 : 24),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                IconButton.filledTonal(
                                  key: const ValueKey('almanac-back'),
                                  tooltip: 'Back to main menu',
                                  onPressed: UiClickSound.wrap(
                                    () => Navigator.of(context).pop(),
                                  ),
                                  icon: const Icon(Icons.arrow_back),
                                  style: IconButton.styleFrom(
                                    backgroundColor: _paper,
                                    foregroundColor: _ink,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'ALMANAC',
                                        style: TextStyle(
                                          fontFamily: 'PixelifySans',
                                          fontSize: 32,
                                          color: _paper,
                                          letterSpacing: 2,
                                        ),
                                      ),
                                      Text(
                                        'Characters of the story',
                                        style: TextStyle(
                                          color: _gold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!narrow)
                                  const Icon(
                                    Icons.auto_stories,
                                    color: _gold,
                                    size: 36,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Expanded(
                              child: narrow
                                  ? SingleChildScrollView(
                                      controller: _pageScroll,
                                      child: Column(
                                        children: [
                                          _collection(narrow: true),
                                          const SizedBox(height: 16),
                                          _details(narrow: true),
                                        ],
                                      ),
                                    )
                                  : Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        SizedBox(
                                          width: math.min(
                                            460,
                                            bounds.maxWidth * .38,
                                          ),
                                          child: _collection(narrow: false),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _details(narrow: false),
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _frame(Widget child, {Color color = _paper}) => Container(
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: _wood, width: 5),
      boxShadow: const [
        BoxShadow(color: Color(0x55000000), offset: Offset(4, 5)),
      ],
    ),
    child: Container(
      decoration: BoxDecoration(border: Border.all(color: _gold, width: 2)),
      child: child,
    ),
  );

  Widget _collection({required bool narrow}) {
    final entries = _entries;
    final grid = LayoutBuilder(
      builder: (context, bounds) => GridView.builder(
        key: ValueKey('roster-$_category-$narrow'),
        shrinkWrap: narrow,
        physics: narrow ? const NeverScrollableScrollPhysics() : null,
        padding: const EdgeInsets.all(12),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: bounds.maxWidth < 330 ? 2 : 3,
          mainAxisExtent: 148,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final entry = entries[index], selected = entry.id == _selected.id;
          return Semantics(
            selected: selected,
            button: true,
            label: entry.name,
            child: Material(
              color: selected
                  ? const Color(0xFFFFE8AB)
                  : const Color(0xFFE4C491),
              shape: Border.all(
                color: selected ? _forest : const Color(0xFFBD955C),
                width: selected ? 3 : 2,
              ),
              child: InkWell(
                key: ValueKey('character-${entry.id}'),
                onTap: UiClickSound.wrap(() => _select(entry, narrow)),
                hoverColor: _gold.withValues(alpha: .3),
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Column(
                    children: [
                      Expanded(child: CharacterPortrait(character: entry)),
                      const SizedBox(height: 5),
                      Text(
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'PixelifySans',
                          color: _ink,
                          fontSize: 16,
                        ),
                      ),
                      if (selected)
                        Container(height: 3, width: 24, color: _forest),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'THE COLLECTION / ${entries.length}',
            style: const TextStyle(
              fontFamily: 'PixelifySans',
              fontSize: 18,
              color: _ink,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final category in [
                'All',
                'Before Creation',
                'Eden',
                'Noah’s family',
              ])
                ChoiceChip(
                  label: Text(category),
                  selected: _category == category,
                  labelStyle: TextStyle(
                    color: _category == category ? _paper : _ink,
                    fontSize: 12,
                  ),
                  selectedColor: _forest,
                  backgroundColor: const Color(0xFFE7CA96),
                  checkmarkColor: _paper,
                  onSelected: (_) => setState(() {
                    UiClickSound.play();
                    _category = category;
                    if (!_entries.contains(_selected)) {
                      _selected = _entries.first;
                    }
                  }),
                ),
            ],
          ),
        ],
      ),
    );
    return _frame(
      Column(
        mainAxisSize: narrow ? MainAxisSize.min : MainAxisSize.max,
        children: [
          header,
          if (narrow) grid else Expanded(child: grid),
        ],
      ),
    );
  }

  Widget _details({required bool narrow}) {
    final entries = _entries, entry = _selected;
    final index = entries.indexOf(entry);
    final content = Padding(
      padding: EdgeInsets.all(narrow ? 18 : 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.chapter.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'PixelifySans',
                    color: _wood,
                    letterSpacing: 1.5,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                '${index + 1} / ${entries.length}',
                style: const TextStyle(color: _wood, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.name,
            key: const ValueKey('almanac-name'),
            style: const TextStyle(
              fontFamily: 'PixelifySans',
              fontSize: 36,
              color: _ink,
            ),
          ),
          Text(entry.role, style: const TextStyle(color: _wood, fontSize: 15)),
          const SizedBox(height: 18),
          Container(
            height: narrow ? 210 : 230,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFC3A16A), width: 2),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF779078), Color(0xFFB6BC88)],
              ),
            ),
            padding: const EdgeInsets.all(14),
            child: CharacterPortrait(character: entry),
          ),
          const SizedBox(height: 20),
          Text(
            entry.description,
            key: const ValueKey('almanac-description'),
            style: const TextStyle(fontSize: 17, height: 1.55, color: _ink),
          ),
          const SizedBox(height: 22),
          const Divider(color: Color(0xFFBF9B62)),
          const SizedBox(height: 8),
          const Text(
            'IN THE BIBLE',
            style: TextStyle(
              fontFamily: 'PixelifySans',
              color: _wood,
              fontSize: 15,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          for (final reference in entry.references)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                reference,
                style: const TextStyle(color: _ink, fontSize: 15),
              ),
            ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                onPressed: index > 0
                    ? UiClickSound.wrap(
                        () => _select(entries[index - 1], narrow),
                      )
                    : null,
                style: TextButton.styleFrom(foregroundColor: _wood),
                child: const Text('‹ Previous'),
              ),
              TextButton(
                onPressed: index < entries.length - 1
                    ? UiClickSound.wrap(
                        () => _select(entries[index + 1], narrow),
                      )
                    : null,
                style: TextButton.styleFrom(foregroundColor: _wood),
                child: const Text('Next ›'),
              ),
            ],
          ),
          if (narrow)
            Center(
              child: TextButton.icon(
                onPressed: UiClickSound.wrap(
                  () => _pageScroll.animateTo(
                    0,
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOut,
                  ),
                ),
                style: TextButton.styleFrom(foregroundColor: _forest),
                icon: const Icon(Icons.grid_view, size: 18),
                label: const Text('Back to characters'),
              ),
            ),
        ],
      ),
    );
    return KeyedSubtree(
      key: _detailKey,
      child: _frame(
        narrow
            ? content
            : SingleChildScrollView(
                key: ValueKey('detail-${entry.id}'),
                child: content,
              ),
      ),
    );
  }
}

/// Draws a single existing pose without creating or altering raster assets.
class CharacterPortrait extends StatefulWidget {
  const CharacterPortrait({required this.character, super.key});
  final AlmanacCharacter character;
  @override
  State<CharacterPortrait> createState() => _CharacterPortraitState();
}

class _CharacterPortraitState extends State<CharacterPortrait> {
  late Future<ui.Image> _image;
  void _load() => _image = Flame.images.load(widget.character.asset);
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CharacterPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.character.asset != widget.character.asset) _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ui.Image>(
    future: _image,
    builder: (context, snapshot) => snapshot.hasData
        ? CustomPaint(
            painter: _PortraitPainter(snapshot.data!, widget.character.crop),
            size: Size.infinite,
          )
        : Center(
            child: Icon(
              snapshot.hasError ? Icons.person_outline : Icons.hourglass_empty,
              color: _wood,
            ),
          ),
  );
}

class _PortraitPainter extends CustomPainter {
  const _PortraitPainter(this.image, this.crop);
  final ui.Image image;
  final Rect crop;
  @override
  void paint(Canvas canvas, Size size) {
    final source = Rect.fromLTWH(
      crop.left * image.width,
      crop.top * image.height,
      crop.width * image.width,
      crop.height * image.height,
    );
    final fitted = applyBoxFit(BoxFit.contain, source.size, size);
    final target = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );
    canvas.drawImageRect(
      image,
      source,
      target,
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(_PortraitPainter old) =>
      old.image != image || old.crop != crop;
}
