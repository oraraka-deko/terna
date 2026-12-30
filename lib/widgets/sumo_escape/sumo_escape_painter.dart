import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:terna/models/sumo_escape/sumo_escape_models.dart';
import 'package:terna/services/sumo_escape/sumo_escape_engine.dart';

class SumoEscapePainter extends CustomPainter {
  final SumoAdminConfig config;
  final List<SumoEntry> entries;
  final List<SumoBall> balls;
  final SumoGateOpening? gate;
  final SumoPhase phase;
  final double pulse;

  SumoEscapePainter({
    required this.config,
    required this.entries,
    required this.balls,
    required this.gate,
    required this.phase,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / SumoEscapeEngine.virtualSize;
    canvas.save();
    canvas.scale(scale, scale);

    final arena = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        config.arenaInset,
        config.arenaInset,
        SumoEscapeEngine.virtualSize - config.arenaInset,
        SumoEscapeEngine.virtualSize - config.arenaInset,
      ),
      Radius.circular(config.cornerRadius),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 400, 400),
        const Radius.circular(24),
      ),
      Paint()..color = const Color(0xFF090A10),
    );

    canvas.drawRRect(
      arena,
      Paint()..color = const Color(0xFF121826),
    );

    _drawWalls(canvas, arena);
    _drawGate(canvas);
    _drawBalls(canvas);
    canvas.restore();
  }

  void _drawWalls(Canvas canvas, RRect arena) {
    final wallPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawRRect(arena, wallPaint);

    if (gate != null && gate!.alerting) {
      final flash = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(pulse * math.pi * 8));
      final alertPaint = Paint()
        ..color = Color.lerp(
          const Color(0xFFEF4444),
          const Color(0xFF3B82F6),
          (math.sin(pulse * math.pi * 10) + 1) / 2,
        )!
            .withValues(alpha: flash)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round;
      _strokeGate(canvas, gate!, alertPaint);
    }
  }

  void _drawGate(Canvas canvas) {
    if (gate == null || !gate!.open) return;
    final gapPaint = Paint()
      ..color = const Color(0xFF090A10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.butt;
    _strokeGate(canvas, gate!, gapPaint);
    final glow = Paint()
      ..color = const Color(0xFF22D3EE).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    _strokeGate(canvas, gate!, glow);
  }

  void _strokeGate(Canvas canvas, SumoGateOpening opening, Paint paint) {
    const samples = 28;
    final path = Path();
    for (var i = 0; i <= samples; i++) {
      final t = opening.startPerimeter + opening.length * (i / samples);
      final p = _pointOnPerimeter(t);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, paint);
  }

  Offset _pointOnPerimeter(double coord) {
    final left = config.arenaInset;
    final top = config.arenaInset;
    final right = SumoEscapeEngine.virtualSize - config.arenaInset;
    final bottom = SumoEscapeEngine.virtualSize - config.arenaInset;
    final side = right - left;
    final straight = math.max(8.0, side - 2 * config.cornerRadius);
    final perimeter = straight * 4;
    var t = coord % perimeter;
    if (t < 0) t += perimeter;
    if (t <= straight) {
      return Offset(left + (t / straight) * side, top);
    }
    t -= straight;
    if (t <= straight) {
      return Offset(right, top + (t / straight) * side);
    }
    t -= straight;
    if (t <= straight) {
      return Offset(right - (t / straight) * side, bottom);
    }
    t -= straight;
    return Offset(left, bottom - (t / straight) * side);
  }

  void _drawBalls(Canvas canvas) {
    final byId = {for (final e in entries) e.playerId: e};
    for (final ball in balls) {
      if (ball.escaped) continue;
      final entry = byId[ball.playerId];
      final color = Color(entry?.colorValue ?? 0xFF22D3EE);
      canvas.drawCircle(
        Offset(ball.x, ball.y),
        ball.radius + 3,
        Paint()..color = color.withValues(alpha: 0.28),
      );
    }
  }

  @override
  bool shouldRepaint(covariant SumoEscapePainter oldDelegate) => true;
}
