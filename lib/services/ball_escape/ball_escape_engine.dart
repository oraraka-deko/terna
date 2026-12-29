import 'dart:math' as math;

import 'package:terna/models/ball_escape/ball_escape_models.dart';
import 'package:terna/services/territory_game/deterministic_random.dart';

/// Pure 120 Hz deterministic client-side physics simulation engine for Ball Escape
class BallEscapeEngine {
  static const double virtualWidth = 400.0;
  static const double virtualHeight = 480.0;
  static const double centerX = 200.0;
  static const double centerY = 220.0;
  static const double baseRingRadius = 145.0; // Base R
  static const double arcThickness = 12.0; // T
  static const double ballRadius = 10.0; // r_b
  static const double gravity = 360.0; // Tuned for punchy elastic bouncing
  static const double floorY = 468.0;
  static const double dt = 1.0 / 120.0; // 120 Hz fixed sub-step
  static const int maxTicks = 3600; // 30s safety cap

  /// Runs the full deterministic simulation given a server seed and difficulty tier
  static BallEscapeSimulationResult simulate(
    String serverSeed,
    BallEscapeDifficulty difficulty,
  ) {
    final prng = DeterministicRandom(serverSeed.isNotEmpty ? serverSeed : 'ball_seed_fallback');

    // 1. Initial conditions from seed
    final startGapAngle = prng.nextDoubleRange(0.0, 2 * math.pi);
    double initialVx = prng.nextDoubleRange(-85.0, 85.0);
    if (initialVx.abs() < 22.0) {
      initialVx = (initialVx >= 0 ? 28.0 : -28.0);
    }
    // Initial launch upward/horizontal
    final initialVy = prng.nextDoubleRange(-70.0, -15.0);

    double x = centerX;
    double y = centerY;
    double vx = initialVx;
    double vy = initialVy;

    final baseGapAngleRad = difficulty.gapAngleRad;
    final angularSpeed = difficulty.ringAngularSpeed;
    final bounceStep = difficulty.bounceStep;

    // Deterministic morph schedule: randomized multi-step ring size and hole changes
    final int step1Bounces = prng.nextInt(2) + 3; // e.g. 3 or 4
    final int step2Bounces = step1Bounces + prng.nextInt(3) + 3; // e.g. 7 to 9
    final int step3Bounces = step2Bounces + prng.nextInt(3) + 4; // e.g. 12 to 15
    final int morphMode = prng.nextInt(3); // 0, 1, or 2 (reverse/different ordering per round)

    double currentRingR = baseRingRadius;
    double currentGapRad = baseGapAngleRad;

    int bounces = 0;
    double multiplier = 1.0;
    bool isEscaped = false;

    final List<BallPhysicsFrame> frames = [];

    // Record initial frame at tick 0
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
    while (tick < maxTicks) {
      tick++;
      final time = tick * dt;
      final currentGapAngle = (startGapAngle + angularSpeed * time) % (2 * math.pi);

      // Multi-step dynamic hole size and ring size changes as bounces increase
      double targetR = baseRingRadius;
      double targetGap = baseGapAngleRad;

      if (morphMode == 0) {
        // Mode 0: Grow larger & wider -> Peak -> Shrink smaller & closer -> Expand
        if (bounces >= step3Bounces) {
          targetR = baseRingRadius * 0.95;
          targetGap = baseGapAngleRad * 0.88;
        } else if (bounces >= step2Bounces) {
          targetR = baseRingRadius * 1.09;
          targetGap = baseGapAngleRad * 1.30;
        } else if (bounces >= step1Bounces) {
          targetR = baseRingRadius * 1.05;
          targetGap = baseGapAngleRad * 1.15;
        }
      } else if (morphMode == 1) {
        // Mode 1: Shrink smaller first -> Grow wider & larger -> Shrink
        if (bounces >= step3Bounces) {
          targetR = baseRingRadius * 0.95;
          targetGap = baseGapAngleRad * 0.88;
        } else if (bounces >= step2Bounces) {
          targetR = baseRingRadius * 1.08;
          targetGap = baseGapAngleRad * 1.25;
        } else if (bounces >= step1Bounces) {
          targetR = baseRingRadius * 0.94;
          targetGap = baseGapAngleRad * 0.86;
        }
      } else {
        // Mode 2: Wider opening -> Closer hole -> Expansion -> Moderate
        if (bounces >= step3Bounces) {
          targetR = baseRingRadius * 1.06;
          targetGap = baseGapAngleRad * 1.18;
        } else if (bounces >= step2Bounces) {
          targetR = baseRingRadius * 0.95;
          targetGap = baseGapAngleRad * 0.88;
        } else if (bounces >= step1Bounces) {
          targetR = baseRingRadius * 1.07;
          targetGap = baseGapAngleRad * 1.22;
        }
      }

      // Slower, smooth and organic lerp towards target ring geometry (120 Hz)
      // 0.007 per tick creates a majestic, gentle morph over 2.0-3.0 seconds
      currentRingR += (targetR - currentRingR) * 0.007;
      currentGapRad += (targetGap - currentGapRad) * 0.007;

      final halfGap = currentGapRad / 2.0;
      final rIn = currentRingR - arcThickness / 2.0;
      final innerContactRadius = rIn - ballRadius;
      final endCapContactRadius = (arcThickness / 2.0) + ballRadius;
      final angularMargin = math.asin((ballRadius / currentRingR).clamp(-1.0, 1.0));

      // Gravity integration
      vy += gravity * dt;
      x += vx * dt;
      y += vy * dt;

      bool bouncedThisTick = false;
      bool escapedThisTick = false;
      double? impactAngle;

      // Wall boundaries (left, right, ceiling)
      if (x - ballRadius <= 0) {
        x = ballRadius;
        vx = -vx * 0.88;
      } else if (x + ballRadius >= virtualWidth) {
        x = virtualWidth - ballRadius;
        vx = -vx * 0.88;
      }
      if (y - ballRadius <= 0) {
        y = ballRadius;
        vy = -vy * 0.85;
      }

      // Ring collision when ball is inside
      if (!isEscaped) {
        final dx = x - centerX;
        final dy = y - centerY;
        final dist = math.sqrt(dx * dx + dy * dy);
        final ballAngle = math.atan2(dy, dx);

        // Gap endpoints (rounded end-caps)
        final cap1Angle = currentGapAngle - halfGap;
        final cap2Angle = currentGapAngle + halfGap;
        final cap1X = centerX + currentRingR * math.cos(cap1Angle);
        final cap1Y = centerY + currentRingR * math.sin(cap1Angle);
        final cap2X = centerX + currentRingR * math.cos(cap2Angle);
        final cap2Y = centerY + currentRingR * math.sin(cap2Angle);

        final dCap1 = math.sqrt((x - cap1X) * (x - cap1X) + (y - cap1Y) * (y - cap1Y));
        final dCap2 = math.sqrt((x - cap2X) * (x - cap2X) + (y - cap2Y) * (y - cap2Y));

        // 1. Check rounded end-cap collision
        if (dCap1 < endCapContactRadius || dCap2 < endCapContactRadius) {
          final closerCapX = dCap1 < dCap2 ? cap1X : cap2X;
          final closerCapY = dCap1 < dCap2 ? cap1Y : cap2Y;
          final capDist = math.min(dCap1, dCap2);

          if (capDist > 0.001) {
            final nx = (x - closerCapX) / capDist;
            final ny = (y - closerCapY) / capDist;
            final vRel = vx * nx + vy * ny;

            if (vRel < 0) {
              // Elastic reflection off end-cap
              vx -= (1.0 + 1.02) * vRel * nx;
              vy -= (1.0 + 1.02) * vRel * ny;

              // Snap position outside cap boundary
              x = closerCapX + nx * (endCapContactRadius + 0.1);
              y = closerCapY + ny * (endCapContactRadius + 0.1);

              bounces++;
              multiplier = quantize(1.0 + bounces * bounceStep);
              bouncedThisTick = true;
              impactAngle = quantize(math.atan2(ny, nx));
            }
          }
        } else {
          // 2. Check angular delta relative to the rotating gap
          var deltaAngle = (ballAngle - currentGapAngle) % (2 * math.pi);
          if (deltaAngle > math.pi) deltaAngle -= 2 * math.pi;
          if (deltaAngle < -math.pi) deltaAngle += 2 * math.pi;

          final isInGap = deltaAngle.abs() < (halfGap - angularMargin);

          if (isInGap) {
            // Ball is passing through opening gap
            if (dist > currentRingR + ballRadius) {
              isEscaped = true;
              escapedThisTick = true;
            }
          } else {
            // Ball hits solid inner ring wall
            if (dist >= innerContactRadius) {
              final ux = dx / (dist > 0.001 ? dist : 1.0);
              final uy = dy / (dist > 0.001 ? dist : 1.0);
              final vRadial = vx * ux + vy * uy;

              if (vRadial > 0) {
                // High bounce energy: energetic restitution on bottom hits (uy > 0.1)
                final effectiveRestitution = uy > 0.1
                    ? (1.03 + 0.07 * uy).clamp(1.0, 1.10)
                    : 0.98;

                vx -= (1.0 + effectiveRestitution) * vRadial * ux;
                vy -= (1.0 + effectiveRestitution) * vRadial * uy;

                // Strong upward impulse when bouncing on the lower half of the ring
                // Allows the ball to easily reach the top and leap out of the top gap!
                if (uy > 0.15) {
                  final upwardKick = 60.0 + (45.0 * uy);
                  vy -= upwardKick;

                  if (bounces >= 1) {
                    vy -= math.min(55.0, bounces * 12.0);
                  }
                }

                // Subtle tangential spin kick from the rotating arc
                final tx = -uy;
                final ty = ux;
                final ringTanSpeed = angularSpeed * currentRingR;
                vx += 0.09 * ringTanSpeed * tx;
                vy += 0.09 * ringTanSpeed * ty;

                // Snap ball strictly inside inner boundary
                x = centerX + ux * (innerContactRadius - 0.05);
                y = centerY + uy * (innerContactRadius - 0.05);

                bounces++;
                multiplier = quantize(1.0 + bounces * bounceStep);
                bouncedThisTick = true;
                impactAngle = quantize(math.atan2(uy, ux));
              }
            }
          }
        }
      } else {
        // Ball has escaped the ring: check if it falls back down onto the outer ring dome
        final dx = x - centerX;
        final dy = y - centerY;
        final dist = math.sqrt(dx * dx + dy * dy);
        final outerContactRadius = currentRingR + (arcThickness / 2.0) + ballRadius;

        if (dist <= outerContactRadius && dist > currentRingR - 25.0) {
          final ux = dx / (dist > 0.001 ? dist : 1.0);
          final uy = dy / (dist > 0.001 ? dist : 1.0);
          final vOuter = vx * ux + vy * uy;

          if (vOuter < 0) {
            // Moving inwards onto outer ring surface -> reflect elastically off exterior
            vx -= (1.0 + 0.88) * vOuter * ux;
            vy -= (1.0 + 0.88) * vOuter * uy;
            x = centerX + ux * (outerContactRadius + 0.1);
            y = centerY + uy * (outerContactRadius + 0.1);
          }
        }
      }

      // Record frame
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

      // Stop simulation when ball crosses the bottom floor
      if (y >= floorY) {
        break;
      }
    }

    // Outcome: Green 💰 (Win) if ball lands in left zone (< splitX); Red 💀 (Loss) if in right zone
    final finalX = quantize(x);
    final finalY = quantize(y);
    final isWin = finalX < difficulty.splitX;

    return BallEscapeSimulationResult(
      frames: frames,
      totalBounces: bounces,
      finalMultiplier: multiplier,
      isWin: isWin,
      finalX: finalX,
      finalY: finalY,
      serverSeed: serverSeed,
      difficulty: difficulty,
      durationSeconds: quantize(tick * dt),
    );
  }
}
