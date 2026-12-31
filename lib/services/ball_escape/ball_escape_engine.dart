import 'dart:convert';
import 'dart:math' as math;

import 'package:terna/models/ball_escape/ball_escape_models.dart';
import 'package:terna/services/territory_game/deterministic_random.dart';

import 'ball_escape_config.dart';

/// Pure 120 Hz deterministic client-side physics simulation engine for Ball Escape
class BallEscapeEngine {
  // Backwards-compatible static constants pointing to the default config
  static const double virtualWidth = 400.0;
  static const double virtualHeight = 480.0;
  static const double centerX = 200.0;
  static const double centerY = 220.0;
  static const double baseRingRadius = 145.0;
  static const double arcThickness = 12.0;
  static const double ballRadius = 10.0;
  static const double gravity = 360.0;
  static const double floorY = 468.0;
  static const double dt = 1.0 / 120.0;
  static const int maxTicks = 3600;

  /// Runs the full deterministic simulation given a server seed, difficulty,
  /// and an optional admin-configured [BallEscapeConfig].
  static BallEscapeSimulationResult simulate(
    String serverSeed,
    BallEscapeDifficulty difficulty, {
    BallEscapeConfig? config,
  }) {
    final cfg = config ?? BallEscapeConfig.defaults();
    final prng = DeterministicRandom(
      serverSeed.isNotEmpty ? serverSeed : 'ball_seed_fallback',
    );

    // 1. Initial conditions from seed
    final startGapAngle = prng.nextDoubleRange(0.0, 2 * math.pi);
    double initialVx = prng.nextDoubleRange(cfg.minInitialVx, cfg.maxInitialVx);
    if (initialVx.abs() < cfg.minInitialVxAbs) {
      initialVx = initialVx >= 0 ? (cfg.minInitialVxAbs + 6.0) : -(cfg.minInitialVxAbs + 6.0);
    }
    final initialVy = prng.nextDoubleRange(cfg.minInitialVy, cfg.maxInitialVy);

    double x = cfg.centerX;
    double y = cfg.centerY;
    double vx = initialVx;
    double vy = initialVy;

    final baseGapAngleRad = cfg.overrideGapAngleRad ?? difficulty.gapAngleRad;
    final angularSpeed = cfg.overrideRingAngularSpeed ?? difficulty.ringAngularSpeed;
    final bounceStep = cfg.overrideBounceStep ?? difficulty.bounceStep;
    final effectiveSplitX = cfg.overrideSplitX ?? difficulty.splitX;

    // Deterministic morph schedule
    final int step1Bounces = prng.nextInt(2) + 3;
    final int step2Bounces = step1Bounces + prng.nextInt(3) + 3;
    final int step3Bounces = step2Bounces + prng.nextInt(3) + 4;
    final int morphMode = prng.nextInt(3);

    final stages = switch (morphMode) {
      0 => cfg.morphMode0,
      1 => cfg.morphMode1,
      _ => cfg.morphMode2,
    };

    double currentRingR = cfg.baseRingRadius;
    double currentGapRad = baseGapAngleRad;

    int bounces = 0;
    double multiplier = 1.0;
    bool isEscaped = false;

    final List<BallPhysicsFrame> frames = [];

    frames.add(BallPhysicsFrame(
      tick: 0,
      time: 0.0,
      x: quantize(x),
      y: quantize(y),
      vx: quantize(vx),
      vy: quantize(vy),
      ringAngle: quantize(startGapAngle),
      bounces: 0,
      multiplier: 1.0,
      isEscaped: false,
      ringRadius: quantize(currentRingR),
      gapAngle: quantize(currentGapRad),
    ));

    int tick = 0;
    while (tick < cfg.maxTicks) {
      tick++;
      final time = tick * cfg.dt;
      final currentGapAngle = (startGapAngle + angularSpeed * time) % (2 * math.pi);

      // Multi-step dynamic hole size and ring size changes
      double targetR = cfg.baseRingRadius;
      double targetGap = baseGapAngleRad;

      if (bounces >= step3Bounces && stages.length > 2) {
        targetR = cfg.baseRingRadius * stages[2].radiusFactor;
        targetGap = baseGapAngleRad * stages[2].gapFactor;
      } else if (bounces >= step2Bounces && stages.length > 1) {
        targetR = cfg.baseRingRadius * stages[1].radiusFactor;
        targetGap = baseGapAngleRad * stages[1].gapFactor;
      } else if (bounces >= step1Bounces && stages.isNotEmpty) {
        targetR = cfg.baseRingRadius * stages[0].radiusFactor;
        targetGap = baseGapAngleRad * stages[0].gapFactor;
      }

      currentRingR += (targetR - currentRingR) * cfg.morphLerpRate;
      currentGapRad += (targetGap - currentGapRad) * cfg.morphLerpRate;

      final halfGap = currentGapRad / 2.0;
      final rIn = currentRingR - cfg.arcThickness / 2.0;
      final innerContactRadius = rIn - cfg.ballRadius;
      final endCapContactRadius = (cfg.arcThickness / 2.0) + cfg.ballRadius;
      final angularMargin = math.asin((cfg.ballRadius / currentRingR).clamp(-1.0, 1.0));

      // Gravity integration
      vy += cfg.gravity * cfg.dt;
      x += vx * cfg.dt;
      y += vy * cfg.dt;

      bool bouncedThisTick = false;
      bool escapedThisTick = false;
      double? impactAngle;

      // Wall boundaries
      if (x - cfg.ballRadius <= 0) {
        x = cfg.ballRadius;
        vx = -vx * cfg.wallRestitutionX;
      } else if (x + cfg.ballRadius >= cfg.virtualWidth) {
        x = cfg.virtualWidth - cfg.ballRadius;
        vx = -vx * cfg.wallRestitutionX;
      }
      if (y - cfg.ballRadius <= 0) {
        y = cfg.ballRadius;
        vy = -vy * cfg.wallRestitutionY;
      }

      if (!isEscaped) {
        final dx = x - cfg.centerX;
        final dy = y - cfg.centerY;
        final dist = math.sqrt(dx * dx + dy * dy);
        final ballAngle = math.atan2(dy, dx);

        final cap1Angle = currentGapAngle - halfGap;
        final cap2Angle = currentGapAngle + halfGap;
        final cap1X = cfg.centerX + currentRingR * math.cos(cap1Angle);
        final cap1Y = cfg.centerY + currentRingR * math.sin(cap1Angle);
        final cap2X = cfg.centerX + currentRingR * math.cos(cap2Angle);
        final cap2Y = cfg.centerY + currentRingR * math.sin(cap2Angle);

        final dCap1 = math.sqrt((x - cap1X) * (x - cap1X) + (y - cap1Y) * (y - cap1Y));
        final dCap2 = math.sqrt((x - cap2X) * (x - cap2X) + (y - cap2Y) * (y - cap2Y));

        if (dCap1 < endCapContactRadius || dCap2 < endCapContactRadius) {
          final closerCapX = dCap1 < dCap2 ? cap1X : cap2X;
          final closerCapY = dCap1 < dCap2 ? cap1Y : cap2Y;
          final capDist = math.min(dCap1, dCap2);

          if (capDist > 0.001) {
            final nx = (x - closerCapX) / capDist;
            final ny = (y - closerCapY) / capDist;
            final vRel = vx * nx + vy * ny;

            if (vRel < 0) {
              vx -= (1.0 + cfg.endCapRestitution) * vRel * nx;
              vy -= (1.0 + cfg.endCapRestitution) * vRel * ny;
              x = closerCapX + nx * (endCapContactRadius + 0.1);
              y = closerCapY + ny * (endCapContactRadius + 0.1);

              bounces++;
              multiplier = quantize(1.0 + bounces * bounceStep);
              bouncedThisTick = true;
              impactAngle = quantize(math.atan2(ny, nx));
            }
          }
        } else {
          var deltaAngle = (ballAngle - currentGapAngle) % (2 * math.pi);
          if (deltaAngle > math.pi) deltaAngle -= 2 * math.pi;
          if (deltaAngle < -math.pi) deltaAngle += 2 * math.pi;

          final isInGap = deltaAngle.abs() < (halfGap - angularMargin);

          if (isInGap) {
            if (dist > currentRingR + cfg.ballRadius) {
              isEscaped = true;
              escapedThisTick = true;
            }
          } else {
            if (dist >= innerContactRadius) {
              final ux = dx / (dist > 0.001 ? dist : 1.0);
              final uy = dy / (dist > 0.001 ? dist : 1.0);
              final vRadial = vx * ux + vy * uy;

              if (vRadial > 0) {
                final effectiveRestitution = uy > 0.1
                    ? (cfg.innerRestitutionBase + cfg.innerRestitutionSlope * uy)
                        .clamp(1.0, cfg.innerRestitutionMax)
                    : cfg.innerRestitutionTop;

                vx -= (1.0 + effectiveRestitution) * vRadial * ux;
                vy -= (1.0 + effectiveRestitution) * vRadial * uy;

                if (uy > 0.15) {
                  final upwardKick = cfg.upwardKickBase + (cfg.upwardKickSlope * uy);
                  vy -= upwardKick;

                  if (bounces >= 1) {
                    vy -= math.min(
                      cfg.upwardKickBounceBonusMax,
                      bounces * cfg.upwardKickBounceBonusPerBounce,
                    );
                  }
                }

                final tx = -uy;
                final ty = ux;
                final ringTanSpeed = angularSpeed * currentRingR;
                vx += cfg.tangentialSpinFactor * ringTanSpeed * tx;
                vy += cfg.tangentialSpinFactor * ringTanSpeed * ty;

                x = cfg.centerX + ux * (innerContactRadius - 0.05);
                y = cfg.centerY + uy * (innerContactRadius - 0.05);

                bounces++;
                multiplier = quantize(1.0 + bounces * bounceStep);
                bouncedThisTick = true;
                impactAngle = quantize(math.atan2(uy, ux));
              }
            }
          }
        }
      } else {
        final dx = x - cfg.centerX;
        final dy = y - cfg.centerY;
        final dist = math.sqrt(dx * dx + dy * dy);
        final outerContactRadius = currentRingR + (cfg.arcThickness / 2.0) + cfg.ballRadius;

        if (dist <= outerContactRadius && dist > currentRingR - 25.0) {
          final ux = dx / (dist > 0.001 ? dist : 1.0);
          final uy = dy / (dist > 0.001 ? dist : 1.0);
          final vOuter = vx * ux + vy * uy;

          if (vOuter < 0) {
            vx -= (1.0 + cfg.outerRingRestitution) * vOuter * ux;
            vy -= (1.0 + cfg.outerRingRestitution) * vOuter * uy;
            x = cfg.centerX + ux * (outerContactRadius + 0.1);
            y = cfg.centerY + uy * (outerContactRadius + 0.1);
          }
        }
      }

      frames.add(BallPhysicsFrame(
        tick: tick,
        time: quantize(time),
        x: quantize(x),
        y: quantize(y),
        vx: quantize(vx),
        vy: quantize(vy),
        ringAngle: quantize(currentGapAngle),
        bounces: bounces,
        multiplier: multiplier,
        isEscaped: isEscaped,
        bouncedThisTick: bouncedThisTick,
        escapedThisTick: escapedThisTick,
        impactAngle: impactAngle,
        ringRadius: quantize(currentRingR),
        gapAngle: quantize(currentGapRad),
      ));

      if (y >= cfg.floorY) {
        break;
      }
    }

    final finalX = quantize(x);
    final finalY = quantize(y);
    final isWin = finalX < effectiveSplitX;

    return BallEscapeSimulationResult(
      frames: frames,
      totalBounces: bounces,
      finalMultiplier: multiplier,
      isWin: isWin,
      finalX: finalX,
      finalY: finalY,
      serverSeed: serverSeed,
      difficulty: difficulty,
      durationSeconds: quantize(tick * cfg.dt),
    );
  }

  /// Runs the simulation AND builds an exportable provably-fair round proof JSON.
  static Map<String, dynamic> simulateWithProofJson({
    required String roundId,
    required String serverSeed,
    required BallEscapeDifficulty difficulty,
    required BallEscapeConfig config,
    bool includeFrames = false,
  }) {
    final result = simulate(serverSeed, difficulty, config: config);
    return {
      'game': 'ball_escape',
      'roundId': roundId,
      'timestampUtc': DateTime.now().toUtc().toIso8601String(),
      'serverSeed': serverSeed,
      'difficulty': difficulty.name,
      'configVersion': config.configVersion,
      'configSnapshot': config.toJson(),
      'outcome': {
        'isWin': result.isWin,
        'totalBounces': result.totalBounces,
        'finalMultiplier': result.finalMultiplier,
        'finalX': result.finalX,
        'finalY': result.finalY,
        'durationSeconds': result.durationSeconds,
        'frameCount': result.frames.length,
      },
      if (includeFrames)
        'frames': result.frames
            .map((f) => {
                  'tick': f.tick,
                  't': f.time,
                  'x': f.x,
                  'y': f.y,
                  'bounces': f.bounces,
                  'mult': f.multiplier,
                  'escaped': f.isEscaped,
                })
            .toList(),
    };
  }

  /// Convenience helper returning a formatted JSON string for audit/download.
  static String exportProofJsonString({
    required String roundId,
    required String serverSeed,
    required BallEscapeDifficulty difficulty,
    required BallEscapeConfig config,
    bool includeFrames = false,
  }) {
    final data = simulateWithProofJson(
      roundId: roundId,
      serverSeed: serverSeed,
      difficulty: difficulty,
      config: config,
      includeFrames: includeFrames,
    );
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Monte Carlo RTP checker for the Admin Panel.
  /// Runs [sampleCount] rounds and reports actual Win %, Avg Multiplier, and RTP %.
  static Map<String, double> estimateRtp({
    required BallEscapeDifficulty difficulty,
    required BallEscapeConfig config,
    int sampleCount = 500,
    String seedPrefix = 'rtp_probe',
  }) {
    int wins = 0;
    double totalPayout = 0.0;
    int totalBounces = 0;

    for (int i = 0; i < sampleCount; i++) {
      final res = simulate('${seedPrefix}_$i', difficulty, config: config);
      totalBounces += res.totalBounces;
      if (res.isWin) {
        wins++;
        totalPayout += res.finalMultiplier;
      }
    }

    final winRatePct = (wins / sampleCount) * 100.0;
    final actualRtpPct = (totalPayout / sampleCount) * 100.0;
    final avgBounces = totalBounces / sampleCount;

    return {
      'sampleCount': sampleCount.toDouble(),
      'winRatePercent': quantize(winRatePct),
      'actualRtpPercent': quantize(actualRtpPct),
      'avgBounces': quantize(avgBounces),
    };
  }
}