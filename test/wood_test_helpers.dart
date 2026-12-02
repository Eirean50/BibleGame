import 'package:itlective/gathering_model.dart';

void advanceWood(GatheringModel model, double seconds) {
  for (var i = 0; i < (seconds * 40).ceil(); i++) {
    model.update(.025);
  }
}

/// Drive the same continuous movement inputs as WASD, following safe tile centers.
void walkWood(GatheringModel model, GatheringCell target) {
  final path = model.findPath(model.cell, target);
  if (path == null) throw StateError('No path to $target');
  for (final cell in [model.cell, ...path]) {
    final x = cell.$1 + .5, y = cell.$2 + .5;
    for (
      var i = 0;
      i < 200 && model.distance(model.x, model.y, x, y) > .01;
      i++
    ) {
      model.update(
        .025,
        moveX: (x - model.x).clamp(-1, 1),
        moveY: (y - model.y).clamp(-1, 1),
      );
    }
    if (model.distance(model.x, model.y, x, y) > .02) {
      throw StateError('Movement blocked at ${model.cell} toward $cell');
    }
  }
}

void chopWood(GatheringModel model, GatheringWood pile) {
  walkWood(model, pile.cell);
  model.interact(pile.x, pile.y);
  advanceWood(model, .6);
}

void repairWoodBridge(GatheringModel model) {
  for (final pile in model.wood.take(2)) {
    chopWood(model, pile);
  }
  walkWood(model, (7, 6));
  model.interact(8.5, 6.5);
  advanceWood(model, 2.1);
}

void finishWoodGame(GatheringModel model) {
  repairWoodBridge(model);
  for (final pile
      in model.wood.where((w) => w.state == WoodState.available).toList()) {
    chopWood(model, pile);
  }
  walkWood(model, GatheringModel.worksite);
  for (var i = 0; i < 8; i++) {
    model.interact(6.5, 5.5);
    advanceWood(model, 3.1);
  }
}
