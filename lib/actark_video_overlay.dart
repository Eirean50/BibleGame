import 'package:flutter/material.dart';

import 'scripture_video_overlay.dart';

const actArkScript = [
  ScriptureVideoLine(
    'For forty days the flood kept coming on the earth, and as the waters increased they lifted the ark high above the earth.',
    'Genesis 7:17',
  ),
  ScriptureVideoLine(
    'The waters rose and increased greatly on the earth, and the ark floated on the surface of the water.',
    'Genesis 7:18',
  ),
  ScriptureVideoLine(
    'They rose greatly on the earth, and all the high mountains under the entire heavens were covered.',
    'Genesis 7:19',
  ),
  ScriptureVideoLine(
    'The waters rose and covered the mountains to a depth of more than fifteen cubits.',
    'Genesis 7:20',
  ),
  ScriptureVideoLine(
    'Every living thing that moved on land perished—birds, livestock, wild animals, all the creatures that swarm over the earth, and all mankind.',
    'Genesis 7:21',
  ),
  ScriptureVideoLine(
    'Everything on dry land that had the breath of life in its nostrils died.',
    'Genesis 7:22',
  ),
  ScriptureVideoLine(
    'Every living thing on the face of the earth was wiped out; people and animals and the creatures that move along the ground and the birds were wiped from the earth. Only Noah was left, and those with him in the ark.',
    'Genesis 7:23',
  ),
  ScriptureVideoLine(
    'The waters flooded the earth for a hundred and fifty days.',
    'Genesis 7:24',
  ),
];

class ActArkVideoOverlay extends StatelessWidget {
  const ActArkVideoOverlay({super.key});
  static const asset = 'assets/images/prepared/actark.mp4';

  @override
  Widget build(BuildContext context) => const ScriptureVideoOverlay(
    asset: asset,
    lines: actArkScript,
    title: 'GENESIS / THE RISING WATERS',
    id: 'actark',
    loop: true,
    interactive: true,
  );
}
