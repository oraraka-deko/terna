import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:terna/models/ball_escape/ball_escape_models.dart';
import 'package:terna/services/ball_escape/ball_escape_engine.dart';

/// Active particle for bounce impact sparks
class ImpactSpark {
  final double x;
  final double y;
  final double vx;
  final double vy;
  final double life; // 0.0 to 1.0 (1.0 = brand new, 0.0 = dead)
  final Color color;

  const ImpactSpark({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.color,
  });

  ImpactSpark copyWith({double? life, double? x, double? y}) {
    return ImpactSpark(
      x: x ?? this.x,
      y: y ?? this.y,
      vx: vx,
      vy: vy,
      life: life ?? this.life,
      color: color,
    );
  }
}

/// High-performance 120 FPS custom painter for Ball Escape arena
class BallEscapePainter extends CustomPainter {
  final BallPhysicsFrame? currentFrame;
  final List<BallEscapePoint> trail;
  final List<ImpactSpark> sparks;
  final BallEscapeDifficulty difficulty;
  final double bounceFlashIntensity; // 0.0 to 1.0
  final bool isWin;
  final bool isFinished;

  static final List<Offset> _ambientDots = _generateAmbientDots();

  BallEscapePainter({
    required this.currentFrame,
    required this.trail,
    required this.sparks,
    required this.difficulty,
    this.bounceFlashIntensity = 0.0,
    this.isWin = false,
    this.isFinished = false,
  });

  static List<Offset> _generateAmbientDots() {
    final dots = <Offset>[];
    final random = math.Random(1337);
    for (int i = 0; i < 30; i++) {
      dots.add(Offset(
        random.nextDouble() * BallEscapeEngine.virtualWidth,
        random.nextDouble() * BallEscapeEngine.virtualHeight,
      ));
    }
    return dots;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Scale coordinate system from 400x480 virtual units to render target
    final scaleX = size.width / BallEscapeEngine.virtualWidth;
    final scaleY = size.height / BallEscapeEngine.virtualHeight;

    canvas.save();
    canvas.scale(scaleX, scaleY);

    final rect = const Rect.fromLTWH(
      0,
      0,
      BallEscapeEngine.virtualWidth,
      BallEscapeEngine.virtualHeight,
    );

    // 1. Deep Obsidian Arena Background (#090A10)
    final bgPaint = Paint()..color = const Color(0xFF090A10);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(20)), bgPaint);

    // 2. Ambient Micro-Dots / Stars
    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    for (int i = 0; i < _ambientDots.length; i++) {
      final dot = _ambientDots[i];
      final radius = (i % 3 == 0) ? 1.4 : 0.8;
      canvas.drawCircle(dot, radius, dotPaint);
    }

    // 3. Rotating Neon Blue Ring Arc with Dynamic Gap & Size
    _drawRotatingArc(canvas);

    // 4. Center Multiplier Display with Fast Awesome Pop Effect (1.00x ... 2.68x boom)
    _drawCenterMultiplier(canvas);

    // 5. Ball Ribbon Trail
    _drawBallTrail(canvas);

    // 6. Impact Spark Particles
    _drawSparks(canvas);

    // 7. Glowing Ball Core + Bloom Aura
    _drawBall(canvas);

    // 8. Bottom Split Bar (Left Green 💰, Right Red 💀)
    _drawBottomSplitBar(canvas);

    canvas.restore();
  }

  void _drawRotatingArc(Canvas canvas) {
    const cx = BallEscapeEngine.centerX;
    const cy = BallEscapeEngine.centerY;
    final r = currentFrame?.ringRadius ?? BallEscapeEngine.baseRingRadius;
    const t = BallEscapeEngine.arcThickness;

    final currentGapAngle = currentFrame?.ringAngle ?? 0.0;
    final gapAngleRad = currentFrame?.gapAngle ?? difficulty.gapAngleRad;
    final sweepAngle = (2 * math.pi) - gapAngleRad;
    final startAngle = currentGapAngle + (gapAngleRad / 2.0);

    final arcRect = Rect.fromCircle(center: const Offset(cx, cy), radius: r);

    // Bounce Flash interpolation: glows brighter/whiter when bouncing
    final flash = bounceFlashIntensity.clamp(0.0, 1.0);
    final glowBlur = 10.0 + (flash * 14.0);

    final glowColor = Color.lerp(
      const Color(0xFF1D4ED8),
      const Color(0xFF60A5FA),
      flash,
    )!;

    final innerStrokeColor = Color.lerp(
      const Color(0xFF60A5FA),
      Colors.white,
      flash,
    )!;

    // Outer Glow Stroke
    final glowPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.65 + flash * 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = t + 6.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur);

    canvas.drawArc(arcRect, startAngle, sweepAngle, false, glowPaint);

    // Inner Crisp Neon Stroke
    final arcPaint = Paint()
      ..color = innerStrokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = t
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, startAngle, sweepAngle, false, arcPaint);
  }

  /// Displays the dynamic multiplier at the center of the ring with fast awesome pop effect
  void _drawCenterMultiplier(Canvas canvas) {
    const cx = BallEscapeEngine.centerX;
    const cy = BallEscapeEngine.centerY;
    final center = const Offset(cx, cy);

    final mult = currentFrame?.multiplier ?? 1.0;
    final flash = bounceFlashIntensity.clamp(0.0, 1.0);

    // 1. Expanding shockwave ring on bounce
    if (flash > 0.04) {
      final shockRadius = 32.0 + (1.0 - flash) * 58.0;
      final shockAlpha = (flash * 0.55).clamp(0.0, 1.0);
      final shockPaint = Paint()
        ..color = const Color(0xFF60A5FA).withValues(alpha: shockAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * flash
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
      canvas.drawCircle(center, shockRadius, shockPaint);
    }

    // 2. Color gradient based on multiplier tiers
    Color baseColor;
    Color glowColor;
    if (mult >= 2.0) {
      baseColor = const Color(0xFF34D399); // Radiant Emerald
      glowColor = const Color(0xFF10B981);
    } else if (mult >= 1.30) {
      baseColor = const Color(0xFFFBBF24); // Vibrant Gold
      glowColor = const Color(0xFFF59E0B);
    } else {
      baseColor = const Color(0xFF93C5FD); // Cyber Cyan
      glowColor = const Color(0xFF3B82F6);
    }

    final textColor = Color.lerp(baseColor, Colors.white, flash * 0.65)!;
    final textGlow = Color.lerp(glowColor, Colors.white, flash)!;

    // Fast awesome scale punch: pops up to 1.45x on each bounce
    final scale = 1.0 + (flash * 0.42);

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);

    // Subtle background aura behind text
    final bgGlowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          textGlow.withValues(alpha: 0.16 + flash * 0.22),
          Colors.transparent,
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 46.0));
    canvas.drawCircle(Offset.zero, 46.0, bgGlowPaint);

    final multText = '${mult.toStringAsFixed(2)}x';
    final textPainter = TextPainter(
      text: TextSpan(
        text: multText,
        style: TextStyle(
          color: textColor,
          fontSize: 32,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
          letterSpacing: -0.5,
          shadows: [
            Shadow(
              color: textGlow.withValues(alpha: 0.8 + flash * 0.2),
              blurRadius: 14.0 + flash * 10.0,
            ),
            Shadow(
              color: Colors.black.withValues(alpha: 0.95),
              blurRadius: 4.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(-textPainter.width / 2, -textPainter.height / 2),
    );

    // If high bounce pop or finished win: show "BOOM!" tag
    if (flash > 0.60 || (isFinished && isWin)) {
      final boomText = (isFinished && isWin) ? 'BOOM!' : 'POP!';
      final boomColor = (isFinished && isWin) ? const Color(0xFF34D399) : const Color(0xFFFBBF24);
      final boomPainter = TextPainter(
        text: TextSpan(
          text: boomText,
          style: TextStyle(
            color: boomColor,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            shadows: [
              Shadow(
                color: boomColor.withValues(alpha: 0.9),
                blurRadius: 8.0,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      boomPainter.paint(
        canvas,
        Offset(-boomPainter.width / 2, textPainter.height / 2 + 2),
      );
    }

    canvas.restore();
  }

  void _drawBallTrail(Canvas canvas) {
    if (trail.length < 2) return;

    for (int i = 0; i < trail.length - 1; i++) {
      final tFrac = i / trail.length; // 0.0 (oldest) to 1.0 (newest)
      final p1 = Offset(trail[i].x, trail[i].y);
      final p2 = Offset(trail[i + 1].x, trail[i + 1].y);

      final alpha = (tFrac * 0.6).clamp(0.0, 1.0);
      final width = (tFrac * 8.0 + 1.5).clamp(1.0, 9.0);

      final trailPaint = Paint()
        ..color = Color.lerp(
          const Color(0xFF1D4ED8),
          const Color(0xFF93C5FD),
          tFrac,
        )!
            .withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(p1, p2, trailPaint);
    }
  }

  void _drawSparks(Canvas canvas) {
    for (final spark in sparks) {
      if (spark.life <= 0) continue;
      final paint = Paint()
        ..color = spark.color.withValues(alpha: spark.life.clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(spark.x, spark.y), 1.8 * spark.life, paint);
    }
  }

  void _drawBall(Canvas canvas) {
    final ballPos = Offset(
      currentFrame?.x ?? BallEscapeEngine.centerX,
      currentFrame?.y ?? BallEscapeEngine.centerY,
    );

    // Multi-stop radial bloom aura
    final bloomPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.95),
          const Color(0xFF93C5FD).withValues(alpha: 0.65),
          const Color(0xFF3B82F6).withValues(alpha: 0.35),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 0.65, 1.0],
      ).createShader(Rect.fromCircle(center: ballPos, radius: 24.0));

    canvas.drawCircle(ballPos, 24.0, bloomPaint);

    // Crisp white core
    final corePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(ballPos, BallEscapeEngine.ballRadius, corePaint);
  }

  void _drawBottomSplitBar(Canvas canvas) {
    const w = BallEscapeEngine.virtualWidth;
    const h = BallEscapeEngine.virtualHeight;
    const floorY = BallEscapeEngine.floorY;
    const barHeight = h - floorY; // 12.0
    final splitX = difficulty.splitX; // Dynamic win/lose division (Easy: 280, Med: 200, Hard: 120)

    // Left Zone: Green 💰 Zone (Width = splitX)
    final leftRect = Rect.fromLTWH(0, floorY, splitX, barHeight);
    final leftGradient = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Color(0xFF10B981),
          Color(0x3310B981),
          Color(0x0010B981),
        ],
        stops: [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, floorY - 30, splitX, 42));

    canvas.drawRect(Rect.fromLTWH(0, floorY - 30, splitX, 42), leftGradient);

    final leftSolidPaint = Paint()..color = const Color(0xFF10B981);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        leftRect,
        bottomLeft: const Radius.circular(20),
      ),
      leftSolidPaint,
    );

    // Right Zone: Crimson 💀 Zone (Width = w - splitX)
    final rightRect = Rect.fromLTWH(splitX, floorY, w - splitX, barHeight);
    final rightGradient = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Color(0xFFEF4444),
          Color(0x33EF4444),
          Color(0x00EF4444),
        ],
        stops: [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(splitX, floorY - 30, w - splitX, 42));

    canvas.drawRect(Rect.fromLTWH(splitX, floorY - 30, w - splitX, 42), rightGradient);

    final rightSolidPaint = Paint()..color = const Color(0xFFEF4444);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        rightRect,
        bottomRight: const Radius.circular(20),
      ),
      rightSolidPaint,
    );

    // Badges floating above the split bar, dynamically centered in their respective zones
    _drawBadge(canvas, Offset(splitX * 0.5, floorY - 24), '💰', const Color(0xFFFBBF24));
    _drawBadge(canvas, Offset(splitX + (w - splitX) * 0.5, floorY - 24), '💀', const Color(0xFFE2E8F0));
  }

  void _drawBadge(Canvas canvas, Offset center, String emoji, Color accentColor) {
    // Badge circle background
    final badgeBgPaint = Paint()
      ..color = const Color(0xFF161A26)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 18.0, badgeBgPaint);

    final badgeBorderPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 18.0, badgeBorderPaint);

    // Text emoji painter
    final textPainter = TextPainter(
      text: TextSpan(
        text: emoji,
        style: const TextStyle(fontSize: 18),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(center.dx - textPainter.width / 2, center.dy - textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant BallEscapePainter oldDelegate) {
    return oldDelegate.currentFrame != currentFrame ||
        oldDelegate.trail.length != trail.length ||
        oldDelegate.sparks.isNotEmpty ||
        sparks.isNotEmpty ||
        oldDelegate.bounceFlashIntensity != bounceFlashIntensity ||
        oldDelegate.isFinished != isFinished;
  }
}
