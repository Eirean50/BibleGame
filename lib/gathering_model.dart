import 'dart:collection';
import 'dart:math' as math;

typedef GatheringCell = (int, int);

enum WoodState { available, collected }

enum GatheringPhase { idle, swinging, repairing, building, complete }

class GatheringWood {
  GatheringWood(this.cell);
  final GatheringCell cell;
  double get x => cell.$1 + .5;
  double get y => cell.$2 + .5;
  WoodState state = WoodState.available;
}

/// Manual movement, timed strikes and inventory-backed bridge/Ark construction.
class GatheringModel {
  static const columns = 20, rows = 12;
  static const arkX = 0.0, arkY = -.2, arkSize = 6.4;
  static const worksite = (6, 5), bridge = (8, 6);
  static const buildDuration = 3.0,
      repairDuration = 2.0,
      swingDuration = .55,
      impactTime = .24;
  static const bridgeCost = 2, arkWoodRequired = 8, carryCapacity = 4;
  static const rocks = <GatheringCell>{
    (14, 2),
    (14, 3),
    (15, 3),
    (12, 5),
    (13, 5),
    (13, 6),
    (15, 8),
    (16, 8),
    (16, 9),
    (3, 8),
    (4, 8),
  };
  final wood = [
    for (final c in <GatheringCell>[
      (2, 6),
      (5, 10),
      (7, 2),
      (6, 8),
      (10, 2),
      (16, 2),
      (11, 7),
      (18, 7),
      (17, 10),
      (11, 10),
    ])
      GatheringWood(c),
  ];
  GatheringPhase phase = GatheringPhase.idle;
  double x = 6.5,
      y = 5.5,
      facing = 1,
      elapsed = 0,
      phaseTime = 0,
      buildProgress = 0,
      pickupGlow = 0;
  bool moving = false, bridgeRepaired = false;
  int inventory = 0, arkWood = 0;
  GatheringWood? _strikeTarget;
  bool _hit = false;
  String message = 'WASD to move. Left click nearby wood to strike.';
  int get collectedCount =>
      wood.where((w) => w.state == WoodState.collected).length;
  int get totalWood => wood.length;
  bool get carrying => inventory > 0;
  int get remainingLeftWood => wood
      .where((w) => w.cell.$1 < bridge.$1 && w.state == WoodState.available)
      .length;
  bool get won => phase == GatheringPhase.complete;
  double get repairProgress => bridgeRepaired
      ? 1
      : phase == GatheringPhase.repairing
      ? (phaseTime / repairDuration).clamp(0, 1)
      : 0;
  GatheringCell get cell => (x.floor(), y.floor());
  bool blocked(GatheringCell c) =>
      c.$1 < 0 ||
      c.$2 < 0 ||
      c.$1 >= columns ||
      c.$2 >= rows ||
      (c.$1 == 8 && (!bridgeRepaired || c.$2 != bridge.$2)) ||
      (c.$1 < 6 && c.$2 <= 3) ||
      rocks.contains(c);
  bool canStand(double px, double py) {
    const radius = .18;
    return [
      for (final dx in [-radius, radius])
        for (final dy in [-radius, radius])
          ((px + dx).floor(), (py + dy).floor()),
    ].every((c) => !blocked(c));
  }

  double distance(double ax, double ay, double bx, double by) =>
      math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));
  bool _near(double px, double py, [double range = 1.55]) =>
      distance(x, y, px, py) <= range;
  bool _clearTo(double px, double py) {
    final steps = (distance(x, y, px, py) * 12).ceil();
    for (var i = 1; i <= steps; i++) {
      final t = i / steps;
      if (blocked(((x + (px - x) * t).floor(), (y + (py - y) * t).floor()))) {
        return false;
      }
    }
    return true;
  }

  void _enter(GatheringPhase next) {
    phase = next;
    phaseTime = 0;
    moving = false;
  }

  /// All world clicks start an action immediately. Out-of-range strikes miss.
  bool interact(double targetX, double targetY) {
    if (phase != GatheringPhase.idle ||
        !targetX.isFinite ||
        !targetY.isFinite) {
      return false;
    }
    if ((targetX - x).abs() > .001) facing = (targetX - x).sign;
    if (!bridgeRepaired &&
        distance(targetX, targetY, 8.5, 6.5) < 1.1 &&
        _near(8.5, 6.5, 1.65)) {
      if (inventory >= bridgeCost) {
        inventory -= bridgeCost;
        _enter(GatheringPhase.repairing);
        message = 'Repairing the bridge...';
        return true;
      }
      message = 'Bridge repair needs 2 wood. Chop wood on this bank first.';
    } else if ((targetX >= 0 && targetX < 6 && targetY >= 0 && targetY < 5.8) ||
        distance(targetX, targetY, 6.5, 5.5) < .8) {
      if (!bridgeRepaired && inventory + remainingLeftWood <= bridgeCost) {
        message = 'Repair the bridge first!';
        return false;
      }
      if (inventory > 0 && arkWood < arkWoodRequired) {
        inventory--;
        arkWood++;
        facing = -1;
        _enter(GatheringPhase.building);
        message = '-1 wood! Building the Ark...';
        return true;
      } else {
        message = 'Bring wood here, then left click to build.';
      }
      return false;
    } else {
      message = 'Move closer to wood, then left click to strike.';
    }
    _strikeTarget = null;
    _hit = false;
    final candidates =
        wood
            .where(
              (w) =>
                  w.state == WoodState.available &&
                  distance(w.x, w.y, targetX, targetY) < .95,
            )
            .toList()
          ..sort(
            (a, b) => distance(
              a.x,
              a.y,
              targetX,
              targetY,
            ).compareTo(distance(b.x, b.y, targetX, targetY)),
          );
    if (candidates.isNotEmpty &&
        _near(candidates.first.x, candidates.first.y) &&
        _clearTo(candidates.first.x, candidates.first.y)) {
      if (inventory >= carryCapacity) {
        message = 'Bag full! Use wood at the Ark or repair the bridge.';
        return false;
      }
      _strikeTarget = candidates.first;
      message = 'Chopping wood...';
    }
    _enter(GatheringPhase.swinging);
    return true;
  }

  List<GatheringCell>? findPath(GatheringCell from, GatheringCell to) {
    if (blocked(from) || blocked(to)) return null;
    final queue = Queue<GatheringCell>()..add(from);
    final previous = <GatheringCell, GatheringCell?>{from: null};
    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      if (current == to) {
        final result = <GatheringCell>[];
        var cursor = to;
        while (cursor != from) {
          result.add(cursor);
          cursor = previous[cursor]!;
        }
        return result.reversed.toList();
      }
      for (final next in [
        (current.$1 + 1, current.$2),
        (current.$1 - 1, current.$2),
        (current.$1, current.$2 + 1),
        (current.$1, current.$2 - 1),
      ]) {
        if (!blocked(next) && !previous.containsKey(next)) {
          previous[next] = current;
          queue.add(next);
        }
      }
    }
    return null;
  }

  void update(double dt, {double moveX = 0, double moveY = 0}) {
    if (won || dt <= 0 || !dt.isFinite) return;
    if (!moveX.isFinite || !moveY.isFinite) {
      moveX = moveY = 0;
    }
    final length = math.sqrt(moveX * moveX + moveY * moveY);
    if (length > 1) {
      moveX /= length;
      moveY /= length;
    }
    var remaining = math.min(dt, .25);
    while (remaining > .000001) {
      final step = math.min(.025, remaining);
      elapsed += step;
      phaseTime += step;
      pickupGlow = math.max(0, pickupGlow - step);
      moving = false;
      switch (phase) {
        case GatheringPhase.idle:
          final oldX = x, oldY = y;
          if (moveX.abs() > .001) facing = moveX.sign;
          final nx = x + moveX * 3.6 * step, ny = y + moveY * 3.6 * step;
          if (canStand(nx, y)) x = nx;
          if (canStand(x, ny)) y = ny;
          moving = (x - oldX).abs() + (y - oldY).abs() > .00001;
        case GatheringPhase.swinging:
          if (!_hit && phaseTime >= impactTime) {
            _hit = true;
            final pile = _strikeTarget;
            if (pile != null &&
                pile.state == WoodState.available &&
                inventory < carryCapacity &&
                _near(pile.x, pile.y) &&
                _clearTo(pile.x, pile.y)) {
              pile.state = WoodState.collected;
              inventory++;
              pickupGlow = 1.2;
              message =
                  '+1 wood! ${bridgeRepaired ? 'Bring wood to the Ark site.' : 'Repair the bridge with 2 wood.'}';
            }
          }
          if (phaseTime >= swingDuration) {
            _strikeTarget = null;
            _enter(GatheringPhase.idle);
          }
        case GatheringPhase.repairing:
          if (phaseTime >= repairDuration) {
            bridgeRepaired = true;
            message = 'Bridge repaired! You can cross now.';
            _enter(GatheringPhase.idle);
          }
        case GatheringPhase.building:
          final t = (phaseTime / buildDuration).clamp(0.0, 1.0);
          buildProgress = (arkWood - 1 + t) / arkWoodRequired;
          if (t >= 1) {
            if (arkWood == arkWoodRequired) {
              _enter(GatheringPhase.complete);
              message = 'The Ark is ready!';
            } else {
              _enter(GatheringPhase.idle);
              message = 'Bring more wood. Left click the Ark site to build.';
            }
          }
        case GatheringPhase.complete:
          break;
      }
      remaining -= step;
    }
  }
}
