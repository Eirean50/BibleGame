import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'flying_bird.dart';

/// Shared crops for the Gathering meadow and Noah's matching cards.
/// Sprite views borrow the images; the scene owns and disposes its clones.
List<List<List<Sprite>>> gatheringAnimalFrames(List<Sprite> art) {
  final frames = <List<List<Sprite>>>[];
  for (var species = 0; species < 6; species++) {
    final image = art[species].image;
    final sexes = <List<Sprite>>[];
    for (var sex = 0; sex < 2; sex++) {
      if (species == 5) {
        sexes.add(
          birdWingAnimation(image).frames.map((f) => f.sprite).toList(),
        );
      } else if (species == 3) {
        // The supplied sheet has five stag poses and two doe poses.
        final crops = sex == 0
            ? const [
                Rect.fromLTWH(85, 45, 450, 500),
                Rect.fromLTWH(1040, 45, 450, 500),
                Rect.fromLTWH(1480, 45, 490, 500),
                Rect.fromLTWH(80, 585, 510, 500),
              ]
            : const [
                Rect.fromLTWH(570, 100, 450, 445),
                Rect.fromLTWH(755, 650, 535, 435),
              ];
        sexes.add([
          for (final c in crops)
            Sprite(
              image,
              srcPosition: Vector2(
                c.left / 2048 * image.width,
                c.top / 1143 * image.height,
              ),
              srcSize: Vector2(
                c.width / 2048 * image.width,
                c.height / 1143 * image.height,
              ),
            ),
        ]);
      } else {
        final top = species == 2
            ? .02
            : species == 4
            ? .2
            : .24;
        final height = species == 2
            ? .95
            : species == 4
            ? .6
            : .61;
        sexes.add([
          for (var frame = 0; frame < 4; frame++)
            Sprite(
              image,
              srcPosition: Vector2(
                frame * image.width / 4,
                (sex + top) * image.height / 2,
              ),
              srcSize: Vector2(image.width / 4, height * image.height / 2),
            ),
        ]);
      }
    }
    frames.add(sexes);
  }
  return frames;
}
