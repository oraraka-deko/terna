import 'package:flutter/material.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/showcase_replay_driver.dart';
import 'package:terna/models/territory_game/territory_models.dart';

class TerritoryReplayRunner extends ShowcaseReplayDriver {
  double puckX = 230;
  double puckY = 230;
  final List<TerritoryPoint> trail = [];
  String winnerName = '';

  @override
  String get gameId => 'territory';

  @override
  Future<void> play(GameReplayRecord record) async {
    beginPlayback();
    trail.clear();
    puckX = 230;
    puckY = 230;
    winnerName = '';
    notifyListeners();
    for (final step in record.steps) {
      if (isStopped) break;
      if (step.type == 'puck') {
        puckX = (step.payload['x'] as num?)?.toDouble() ?? puckX;
        puckY = (step.payload['y'] as num?)?.toDouble() ?? puckY;
        trail.add(TerritoryPoint(puckX, puckY));
        if (trail.length > 24) trail.removeAt(0);
      } else if (step.type == 'winner') {
        winnerName = step.payload['name'] as String? ?? '';
      }
      notifyListeners();
      await waitMs(step.delayMs);
    }
  }

  @override
  Widget buildStage() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            winnerName.isEmpty ? 'ARENA HOCKEY' : '$winnerName wins',
            style: const TextStyle(
              color: Color(0xFF2DD4BF),
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: CustomPaint(
              painter: _TerritoryReplayPainter(puckX: puckX, puckY: puckY, trail: trail),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

class _TerritoryReplayPainter extends CustomPainter {
  final double puckX;
  final double puckY;
  final List<TerritoryPoint> trail;

  _TerritoryReplayPainter({
    required this.puckX,
    required this.puckY,
    required this.trail,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 460.0;
    final origin = Offset(
      (size.width - 460 * scale) / 2,
      (size.height - 460 * scale) / 2,
    );
    final board = Rect.fromLTWH(origin.dx, origin.dy, 460 * scale, 460 * scale);
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(16)),
      Paint()..color = const Color(0xFF0F172A),
    );
    final trailPaint = Paint()
      ..color = const Color(0xFF2DD4BF).withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    if (trail.length > 1) {
      final path = Path()
        ..moveTo(origin.dx + trail.first.x * scale, origin.dy + trail.first.y * scale);
      for (final p in trail.skip(1)) {
        path.lineTo(origin.dx + p.x * scale, origin.dy + p.y * scale);
      }
      canvas.drawPath(path, trailPaint);
    }
    canvas.drawCircle(
      Offset(origin.dx + puckX * scale, origin.dy + puckY * scale),
      8,
      Paint()..color = const Color(0xFFFBBF24),
    );
  }

  @override
  bool shouldRepaint(covariant _TerritoryReplayPainter oldDelegate) => true;
}

GameReplayRecord buildTerritoryReplay({
  required RoundHistoryRecord history,
  required double bet,
  required double winAmount,
  required double multiplier,
}) {
  final steps = <ReplayStepEvent>[];
  final points = history.trajectory?.points ?? const <PhysicsPoint>[];
  for (var i = 0; i < points.length; i += 6) {
    steps.add(ReplayStepEvent(
      type: 'puck',
      delayMs: 32,
      payload: {'x': points[i].x, 'y': points[i].y},
    ));
  }
  steps.add(ReplayStepEvent(
    type: 'winner',
    delayMs: 400,
    payload: {'name': history.winner.username},
  ));
  return GameReplayRecord(
    gameId: 'territory',
    roundId: 'territory-${history.roundId}',
    serverSeedHash: history.serverSeedHash,
    clientSeed: 'territory',
    nonce: history.roundId,
    bet: bet,
    winAmount: winAmount,
    multiplier: multiplier,
    proofHash: history.revealedServerSeed,
    steps: steps,
  );
}
