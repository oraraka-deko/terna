import 'package:flutter_test/flutter_test.dart';
import 'package:terna/models/sumo_escape/sumo_escape_models.dart';
import 'package:terna/services/sumo_escape/sumo_escape_engine.dart';

SumoEntry entry(String id, double value) {
  return SumoEntry(
    playerId: id,
    name: id,
    colorValue: 0xFF22D3EE,
    starsAmount: 10,
    gramAmount: 0,
    normalizedValue: value,
  );
}

void main() {
  const config = SumoAdminConfig();

  test('normalized mixed weight uses rates only for sizing', () {
    final value = sumoNormalizedValue(
      starsAmount: 10,
      gramAmount: 0.2,
      starRate: 0.012,
      gramRate: 5,
    );
    expect(value, closeTo(1.12, 1e-9));
  });

  test('larger bets spawn larger clamped radii and launch toward center', () {
    final engine = SumoEscapeEngine(config: config, seed: 'size-seed');
    final balls = engine.spawnBalls([
      entry('a', 1),
      entry('b', 10),
    ]);
    expect(balls[1].radius, greaterThan(balls[0].radius));
    expect(balls[0].radius, inInclusiveRange(config.minRadiusPx, config.maxRadiusPx));
    expect(balls[1].radius, inInclusiveRange(config.minRadiusPx, config.maxRadiusPx));
    engine.launchTowardCenter(balls);
    for (final ball in balls) {
      final dx = SumoEscapeEngine.center - ball.x;
      final dy = SumoEscapeEngine.center - ball.y;
      expect(ball.vx * dx + ball.vy * dy, greaterThan(0));
    }
  });

  test('zero gravity keeps balls moving and anti-stall restores speed', () {
    final engine = SumoEscapeEngine(config: config, seed: 'stall-seed');
    final balls = engine.spawnBalls([entry('a', 1), entry('b', 1)]);
    balls[0].vx = 0;
    balls[0].vy = 0;
    engine.step(balls, null);
    final speed = balls[0].vx * balls[0].vx + balls[0].vy * balls[0].vy;
    expect(speed, greaterThan(config.minSpeedFloor * config.minSpeedFloor * 0.5));
    final yBefore = balls[0].y;
    for (var i = 0; i < 30; i++) {
      engine.step(balls, null);
    }
    expect((balls[0].y - yBefore).abs() + balls[0].vx.abs(), greaterThan(0));
  });

  test('open gate lets a ball escape and last remaining ball wins', () {
    final engine = SumoEscapeEngine(config: config, seed: 'gate-seed');
    final balls = engine.spawnBalls([entry('a', 1), entry('b', 1)]);
    final gate = SumoGateOpening(
      startPerimeter: 0,
      length: engine.straight,
      wall: SumoWall.top,
      alerting: false,
      open: true,
    );
    balls[0].x = 200;
    balls[0].y = engine.top + 2;
    balls[0].vx = 0;
    balls[0].vy = -80;
    balls[1].x = 200;
    balls[1].y = 220;
    balls[1].vx = 10;
    balls[1].vy = 10;
    var escaped = false;
    for (var t = 0; t < 240; t++) {
      engine.step(balls, gate);
      final events = engine.collectEscapes(balls, gate, t);
      if (events.any((e) => e.playerId == 'a')) escaped = true;
      if (engine.winnerId(balls) != null) break;
    }
    expect(escaped, isTrue);
    expect(engine.winnerId(balls), 'b');
  });

  test('200 ball stress step stays finite', () {
    final engine = SumoEscapeEngine(config: config, seed: 'stress');
    final entries = List.generate(200, (i) => entry('n$i', 0.5 + (i % 9) * 0.2));
    final balls = engine.spawnBalls(entries);
    engine.launchTowardCenter(balls);
    final gate = engine.pickGate(
      balls: balls,
      recentEscapes: const [],
      remaining: balls.length,
      elapsed: 0,
      gateCycle: 1,
      alerting: false,
      open: true,
    );
    for (var t = 0; t < 240; t++) {
      engine.step(balls, gate);
      engine.collectEscapes(balls, gate, t);
    }
    for (final ball in balls) {
      expect(ball.x.isFinite, isTrue);
      expect(ball.y.isFinite, isTrue);
      expect(ball.vx.isFinite, isTrue);
      expect(ball.vy.isFinite, isTrue);
    }
  });
}
