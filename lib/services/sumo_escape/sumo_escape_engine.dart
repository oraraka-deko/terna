import 'dart:math' as math;

import 'package:terna/models/sumo_escape/sumo_escape_models.dart';
import 'package:terna/services/territory_game/deterministic_random.dart';

class SumoEscapeEngine {
  static const double virtualSize = 400;
  static const double dt = 1 / 120;
  static const double center = 200;

  final SumoAdminConfig config;
  final DeterministicRandom rng;

  SumoEscapeEngine({
    required this.config,
    required String seed,
  }) : rng = DeterministicRandom(seed);

  double get left => config.arenaInset;
  double get top => config.arenaInset;
  double get right => virtualSize - config.arenaInset;
  double get bottom => virtualSize - config.arenaInset;
  double get side => right - left;
  double get straight => math.max(8, side - 2 * config.cornerRadius);
  double get perimeter => straight * 4;

  List<SumoBall> spawnBalls(List<SumoEntry> entries) {
    if (entries.isEmpty) return [];
    final firstValue = math.max(1e-9, entries.first.normalizedValue);
    final raw = <double>[];
    for (final entry in entries) {
      final ratio = math.max(0.15, entry.normalizedValue / firstValue);
      raw.add(14.0 * ratio);
    }
    final maxRaw = raw.reduce(math.max);
    final minRaw = raw.reduce(math.min);
    var zoom = 1.0;
    if (maxRaw > config.maxRadiusPx) {
      zoom = config.maxRadiusPx / maxRaw;
    }
    final radii = raw.map((r) {
      var rendered = r * zoom;
      if (maxRaw / math.max(minRaw, 0.01) > 3.2) {
        final t = (r - minRaw) / math.max(1e-6, maxRaw - minRaw);
        rendered = config.minRadiusPx +
            t * (config.maxRadiusPx - config.minRadiusPx) * 0.92;
      }
      return rendered.clamp(config.minRadiusPx, config.maxRadiusPx);
    }).toList();

    final order = List<int>.generate(entries.length, (i) => i)
      ..sort((a, b) => radii[b].compareTo(radii[a]));

    final balls = List<SumoBall?>.filled(entries.length, null);
    for (var slot = 0; slot < order.length; slot++) {
      final i = order[slot];
      final cols = math.max(1, math.sqrt(entries.length).ceil());
      final row = slot ~/ cols;
      final col = slot % cols;
      final span = side - 48;
      final x = left + 24 + (cols == 1 ? span / 2 : col * span / (cols - 1));
      final y = top + 36 + row * 28.0;
      balls[i] = SumoBall(
        playerId: entries[i].playerId,
        x: x.clamp(left + radii[i] + 2, right - radii[i] - 2),
        y: y.clamp(top + radii[i] + 2, bottom - radii[i] - 2),
        vx: 0,
        vy: 0,
        radius: radii[i],
        mass: math.max(0.35, radii[i] * radii[i] / 80),
      );
    }
    return balls.cast<SumoBall>();
  }

  void launchTowardCenter(List<SumoBall> balls) {
    for (final ball in balls) {
      if (ball.escaped) continue;
      final dx = center - ball.x;
      final dy = center - ball.y;
      final dist = math.max(1.0, math.sqrt(dx * dx + dy * dy));
      final jitter = rng.nextDoubleRange(-0.18, 0.18);
      final nx = dx / dist;
      final ny = dy / dist;
      final tx = -ny;
      final ty = nx;
      final impulse = config.launchImpulse * (0.86 + rng.nextDouble() * 0.22);
      ball.vx = (nx + tx * jitter) * impulse;
      ball.vy = (ny + ty * jitter) * impulse;
    }
  }

  SumoGateOpening pickGate({
    required List<SumoBall> balls,
    required List<SumoEscapeEvent> recentEscapes,
    required int remaining,
    required double elapsed,
    required int gateCycle,
    required bool alerting,
    required bool open,
  }) {
    final scores = List<double>.filled(4, 1);
    for (var w = 0; w < 4; w++) {
      final wall = SumoWall.values[w];
      final recent = recentEscapes.where((e) => e.wall == wall.name).length;
      scores[w] -= recent * 0.45;
      for (final ball in balls) {
        if (ball.escaped) continue;
        final near = _distanceToWall(ball, wall);
        if (near < 70) {
          scores[w] += (1.0 / math.max(8, ball.radius)) * 8;
        }
      }
      scores[w] += rng.nextDouble() * 0.35;
    }
    var best = 0;
    for (var i = 1; i < 4; i++) {
      if (scores[i] > scores[best]) best = i;
    }
    final wall = SumoWall.values[best];
    final endgame = remaining <= 2 ||
        elapsed >= config.longRoundSeconds ||
        gateCycle >= 6;
    double length;
    double start;
    if (endgame) {
      final t = ((gateCycle - 4).clamp(0, 3)) / 3.0;
      final ratio = config.endgameWidenMin +
          (config.endgameWidenMax - config.endgameWidenMin) * t;
      length = perimeter * ratio.clamp(config.endgameWidenMin, config.endgameWidenMax);
      start = best * straight;
    } else {
      length = straight * (0.28 + rng.nextDouble() * 0.12);
      final offset = rng.nextDouble() * math.max(0, straight - length);
      start = best * straight + offset;
    }
    return SumoGateOpening(
      startPerimeter: start % perimeter,
      length: length.clamp(18, perimeter * config.endgameWidenMax),
      wall: wall,
      alerting: alerting,
      open: open,
    );
  }

  void step(List<SumoBall> balls, SumoGateOpening? gate) {
    for (final ball in balls) {
      if (ball.escaped) continue;
      ball.x += ball.vx * dt;
      ball.y += ball.vy * dt;
    }
    _collideBalls(balls);
    for (final ball in balls) {
      if (ball.escaped) continue;
      _collideArena(ball, gate);
      _antiStall(ball);
    }
  }

  List<SumoEscapeEvent> collectEscapes(
    List<SumoBall> balls,
    SumoGateOpening? gate,
    int tick,
  ) {
    final events = <SumoEscapeEvent>[];
    if (gate == null || !gate.open) return events;
    for (final ball in balls) {
      if (ball.escaped) continue;
      if (_escapedThroughGate(ball, gate)) {
        ball.escaped = true;
        events.add(
          SumoEscapeEvent(
            tick: tick,
            playerId: ball.playerId,
            wall: gate.wall.name,
            x: ball.x,
            y: ball.y,
          ),
        );
      }
    }
    return events;
  }

  String? winnerId(List<SumoBall> balls) {
    final alive = balls.where((b) => !b.escaped).toList();
    if (alive.length == 1) return alive.first.playerId;
    if (alive.isEmpty && balls.isNotEmpty) {
      return balls.last.playerId;
    }
    return null;
  }

  void _collideBalls(List<SumoBall> balls) {
    for (var i = 0; i < balls.length; i++) {
      final a = balls[i];
      if (a.escaped) continue;
      for (var j = i + 1; j < balls.length; j++) {
        final b = balls[j];
        if (b.escaped) continue;
        final dx = b.x - a.x;
        final dy = b.y - a.y;
        final dist = math.sqrt(dx * dx + dy * dy);
        final minDist = a.radius + b.radius;
        if (dist <= 0.0001 || dist >= minDist) continue;
        final nx = dx / dist;
        final ny = dy / dist;
        final overlap = minDist - dist;
        final invMass = 1 / a.mass + 1 / b.mass;
        a.x -= nx * overlap * (1 / a.mass) / invMass;
        a.y -= ny * overlap * (1 / a.mass) / invMass;
        b.x += nx * overlap * (1 / b.mass) / invMass;
        b.y += ny * overlap * (1 / b.mass) / invMass;

        final rvx = b.vx - a.vx;
        final rvy = b.vy - a.vy;
        final velN = rvx * nx + rvy * ny;
        if (velN > 0) continue;
        final impulse = -(1 + config.bounciness) * velN / invMass;
        a.vx -= impulse * nx / a.mass;
        a.vy -= impulse * ny / a.mass;
        b.vx += impulse * nx / b.mass;
        b.vy += impulse * ny / b.mass;
      }
    }
  }

  void _collideArena(SumoBall ball, SumoGateOpening? gate) {
    final r = config.cornerRadius;
    final minX = left + ball.radius;
    final maxX = right - ball.radius;
    final minY = top + ball.radius;
    final maxY = bottom - ball.radius;

    bool inGate = gate != null &&
        gate.open &&
        _perimeterContains(gate, _perimeterCoord(ball.x, ball.y));

    // Straight walls
    if (ball.x < minX && ball.y >= top + r && ball.y <= bottom - r) {
      if (!(inGate && gate.wall == SumoWall.left)) {
        ball.x = minX;
        _bounceWall(ball, 1, 0);
      }
    } else if (ball.x > maxX && ball.y >= top + r && ball.y <= bottom - r) {
      if (!(inGate && gate.wall == SumoWall.right)) {
        ball.x = maxX;
        _bounceWall(ball, -1, 0);
      }
    }
    if (ball.y < minY && ball.x >= left + r && ball.x <= right - r) {
      if (!(inGate && gate.wall == SumoWall.top)) {
        ball.y = minY;
        _bounceWall(ball, 0, 1);
      }
    } else if (ball.y > maxY && ball.x >= left + r && ball.x <= right - r) {
      if (!(inGate && gate.wall == SumoWall.bottom)) {
        ball.y = maxY;
        _bounceWall(ball, 0, -1);
      }
    }

    _collideCorner(ball, left + r, top + r, -1, -1, inGate);
    _collideCorner(ball, right - r, top + r, 1, -1, inGate);
    _collideCorner(ball, left + r, bottom - r, -1, 1, inGate);
    _collideCorner(ball, right - r, bottom - r, 1, 1, inGate);
  }

  void _collideCorner(
    SumoBall ball,
    double cx,
    double cy,
    int sx,
    int sy,
    bool inGate,
  ) {
    final inCornerX = sx < 0 ? ball.x < cx : ball.x > cx;
    final inCornerY = sy < 0 ? ball.y < cy : ball.y > cy;
    if (!inCornerX || !inCornerY) return;
    final dx = ball.x - cx;
    final dy = ball.y - cy;
    final dist = math.sqrt(dx * dx + dy * dy);
    final limit = config.cornerRadius - ball.radius;
    if (dist <= limit || dist < 0.0001) return;
    if (inGate) return;
    final nx = dx / dist;
    final ny = dy / dist;
    ball.x = cx + nx * limit;
    ball.y = cy + ny * limit;
    _bounceWall(ball, -nx, -ny);
  }

  void _bounceWall(SumoBall ball, double nx, double ny) {
    final vn = ball.vx * nx + ball.vy * ny;
    if (vn >= 0) return;
    ball.vx -= (1 + config.bounciness) * vn * nx;
    ball.vy -= (1 + config.bounciness) * vn * ny;
    final tx = -ny;
    final ty = nx;
    final sign = rng.nextDouble() < 0.5 ? -1.0 : 1.0;
    ball.vx += tx * config.antiStallImpulse * sign;
    ball.vy += ty * config.antiStallImpulse * sign;
  }

  void _antiStall(SumoBall ball) {
    final speed = math.sqrt(ball.vx * ball.vx + ball.vy * ball.vy);
    if (speed >= config.minSpeedFloor) return;
    if (speed < 0.001) {
      final angle = rng.nextDouble() * math.pi * 2;
      ball.vx = math.cos(angle) * config.minSpeedFloor;
      ball.vy = math.sin(angle) * config.minSpeedFloor;
      return;
    }
    final scale = config.minSpeedFloor / speed;
    ball.vx *= scale;
    ball.vy *= scale;
    ball.vx += (rng.nextDouble() - 0.5) * config.antiStallImpulse;
    ball.vy += (rng.nextDouble() - 0.5) * config.antiStallImpulse;
  }

  bool _escapedThroughGate(SumoBall ball, SumoGateOpening gate) {
    final outside = ball.x < left - 1 ||
        ball.x > right + 1 ||
        ball.y < top - 1 ||
        ball.y > bottom + 1;
    if (!outside) return false;
    return _perimeterContains(gate, _perimeterCoord(ball.x, ball.y));
  }

  bool _perimeterContains(SumoGateOpening gate, double coord) {
    final start = gate.startPerimeter;
    final end = start + gate.length;
    if (end <= perimeter) {
      return coord >= start && coord <= end;
    }
    return coord >= start || coord <= (end - perimeter);
  }

  double _perimeterCoord(double x, double y) {
    final dl = (x - left).abs();
    final dr = (x - right).abs();
    final dt = (y - top).abs();
    final db = (y - bottom).abs();
    final nearest = math.min(math.min(dl, dr), math.min(dt, db));
    if (nearest == dt) {
      return ((x - left) / side) * straight;
    }
    if (nearest == dr) {
      return straight + ((y - top) / side) * straight;
    }
    if (nearest == db) {
      return straight * 2 + ((right - x) / side) * straight;
    }
    return straight * 3 + ((bottom - y) / side) * straight;
  }

  double _distanceToWall(SumoBall ball, SumoWall wall) {
    return switch (wall) {
      SumoWall.top => ball.y - top,
      SumoWall.bottom => bottom - ball.y,
      SumoWall.left => ball.x - left,
      SumoWall.right => right - ball.x,
    };
  }
}
