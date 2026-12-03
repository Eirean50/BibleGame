import 'package:flutter/material.dart';

import 'scripture_video_overlay.dart';

const boardingDialogue =
    'The Lord then said to Noah, “Go into the ark, you and your whole family, '
    'because I have found you righteous in this generation.”';

class BoardingVideoOverlay extends StatelessWidget {
  const BoardingVideoOverlay({super.key, this.onFinished});
  static const asset = 'assets/images/prepared/boardark-enhanced.mp4';
  final VoidCallback? onFinished;

  @override
  Widget build(BuildContext context) => ScriptureVideoOverlay(
    asset: asset,
    title: 'GENESIS / ENTERING THE ARK',
    id: 'boarding',
    lines: const [ScriptureVideoLine(boardingDialogue, 'Genesis 7:1')],
    onFinished: onFinished,
  );
}
