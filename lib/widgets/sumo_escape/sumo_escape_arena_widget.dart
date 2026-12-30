import 'package:flutter/material.dart';
import 'package:terna/models/sumo_escape/sumo_escape_models.dart';
import 'package:terna/services/sumo_escape/sumo_escape_engine.dart';
import 'package:terna/widgets/sumo_escape/sumo_escape_painter.dart';

class SumoEscapeArenaWidget extends StatelessWidget {
  final SumoAdminConfig config;
  final List<SumoEntry> entries;
  final List<SumoBall> balls;
  final SumoGateOpening? gate;
  final SumoPhase phase;
  final double pulse;

  const SumoEscapeArenaWidget({
    super.key,
    required this.config,
    required this.entries,
    required this.balls,
    required this.gate,
    required this.phase,
    required this.pulse,
  });

  @override
  Widget build(BuildContext context) {
    final byId = {for (final e in entries) e.playerId: e};
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final scale = side / SumoEscapeEngine.virtualSize;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            CustomPaint(
              size: Size(side, side),
              painter: SumoEscapePainter(
                config: config,
                entries: entries,
                balls: balls,
                gate: gate,
                phase: phase,
                pulse: pulse,
              ),
            ),
            for (final ball in balls)
              if (!ball.escaped)
                _ProfileBall(
                  entry: byId[ball.playerId],
                  ball: ball,
                  scale: scale,
                ),
          ],
        );
      },
    );
  }
}

class _ProfileBall extends StatelessWidget {
  final SumoEntry? entry;
  final SumoBall ball;
  final double scale;

  const _ProfileBall({
    required this.entry,
    required this.ball,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final radius = ball.radius * scale;
    final color = Color(entry?.colorValue ?? 0xFF22D3EE);
    final avatar = entry?.avatarAssetPath ?? '';
    final rawName = entry?.name ?? '?';
    final label = entry?.isHouseKeeper == true
        ? 'HK'
        : (rawName.startsWith('@') && rawName.length > 1
            ? rawName[1].toUpperCase()
            : (rawName.isNotEmpty ? rawName[0].toUpperCase() : '?'));

    return Positioned(
      left: ball.x * scale - radius,
      top: ball.y * scale - radius,
      width: radius * 2,
      height: radius * 2,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.45),
              blurRadius: 8,
            ),
          ],
        ),
        child: ClipOval(
          child: avatar.isNotEmpty
              ? Image.asset(
                  avatar,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => _FallbackFace(
                    color: color,
                    label: label,
                  ),
                )
              : _FallbackFace(color: color, label: label),
        ),
      ),
    );
  }
}

class _FallbackFace extends StatelessWidget {
  final Color color;
  final String label;

  const _FallbackFace({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}
