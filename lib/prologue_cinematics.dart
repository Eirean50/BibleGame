import 'package:flutter/material.dart';

import 'scripture_video_overlay.dart';

const luciferFallDialogue = [
  ScriptureVideoLine(
    'You were once the most beautiful of all the angels, O Lucifer, radiant star of the morning!',
    '',
  ),
  ScriptureVideoLine(
    'Once adorned with the splendor of Heaven, you stood in the presence of the Almighty. Yet your pride has become your ruin, and your glory has turned to ashes.',
    '',
  ),
  ScriptureVideoLine(
    'Behold how far you have fallen! From the highest heavens, you shall now descend into the darkest depths of the abyss, where the light you once possessed shall shine upon you no more.',
    '',
  ),
];

class PrologueMovie extends StatelessWidget {
  const PrologueMovie({
    super.key,
    required this.name,
    required this.onFinished,
  });
  final String name;
  final VoidCallback onFinished;
  @override
  Widget build(BuildContext context) => ScriptureVideoOverlay(
    asset: 'assets/images/prepared/$name.mp4',
    lines: const [],
    title: '',
    id: name,
    endHold: .3,
    onFinished: onFinished,
  );
}

class HellSceneOverlay extends StatelessWidget {
  const HellSceneOverlay({super.key, required this.onFinished});
  final VoidCallback onFinished;
  @override
  Widget build(BuildContext context) => ScriptureVideoOverlay(
    asset: 'assets/images/prepared/hell.gif',
    animatedImage: true,
    lines: luciferFallDialogue,
    title: 'PROLOGUE / THE FALL',
    id: 'hell',
    loop: true,
    interactive: true,
    finishOnLastLine: true,
    endHold: 0,
    onFinished: onFinished,
  );
}
