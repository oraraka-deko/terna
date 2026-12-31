import 'dart:math' as math;

/// Round floating point numbers to 2 decimal places to eliminate cross-platform drift
double quantize(double v) => (v * 100).round() / 100.0;

/// Game difficulty tiers
enum BallEscapeDifficulty {
  easy,
  medium,
  hard;

  String get label {
    switch (this) {
      case BallEscapeDifficulty.easy:
        return 'Easy';
      case BallEscapeDifficulty.medium:
        return 'Medium';
      case BallEscapeDifficulty.hard:
        return 'Hard';
    }
  }

  /// Opening gap angle in degrees
  double get gapAngleDeg {
    switch (this) {
      case BallEscapeDifficulty.easy:
        return 78.0;
      case BallEscapeDifficulty.medium:
        return 54.0;
      case BallEscapeDifficulty.hard:
        return 36.0;
    }
  }

  /// Opening gap angle in radians
  double get gapAngleRad => gapAngleDeg * math.pi / 180.0;

  /// Ring rotation speed in radians / second
  double get ringAngularSpeed {
    switch (this) {
      case BallEscapeDifficulty.easy:
        return 1.30;
      case BallEscapeDifficulty.medium:
        return 1.85;
      case BallEscapeDifficulty.hard:
        return 2.50;
    }
  }

  /// Multiplier step added on every ring bounce
  double get bounceStep {
    switch (this) {
      case BallEscapeDifficulty.easy:
        return 0.05;
      case BallEscapeDifficulty.medium:
        return 0.10;
      case BallEscapeDifficulty.hard:
        return 0.25;
    }
  }

  /// Floor X boundary separating Green 💰 (Win) from Red 💀 (Lose)
  /// Total width is 400.0:
  /// - Easy: 280.0 (70% Green Win zone, 30% Red Lose zone)
  /// - Medium: 200.0 (50% Green Win zone, 50% Red Lose zone)
  /// - Hard: 120.0 (30% Green Win zone, 70% Red Lose zone)
  double get splitX {
    switch (this) {
      case BallEscapeDifficulty.easy:
        return 280.0;
      case BallEscapeDifficulty.medium:
        return 200.0;
      case BallEscapeDifficulty.hard:
        return 120.0;
    }
  }

  /// Display win chance percentage for HUD / info badge
  int get winChancePercent {
    switch (this) {
      case BallEscapeDifficulty.easy:
        return 70;
      case BallEscapeDifficulty.medium:
        return 50;
      case BallEscapeDifficulty.hard:
        return 30;
    }
  }

  static BallEscapeDifficulty fromString(String val) {
    switch (val.toLowerCase()) {
      case 'easy':
        return BallEscapeDifficulty.easy;
      case 'hard':
        return BallEscapeDifficulty.hard;
      case 'medium':
      default:
        return BallEscapeDifficulty.medium;
    }
  }
}

/// A 2D point with quantized coordinates
class BallEscapePoint {
  final double x;
  final double y;

  const BallEscapePoint(this.x, this.y);

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  factory BallEscapePoint.fromJson(Map<String, dynamic> json) =>
      BallEscapePoint(
        (json['x'] as num).toDouble(),
        (json['y'] as num).toDouble(),
      );

  @override
  String toString() => '($x, $y)';
}

/// Recorded simulation physics tick at 120 Hz
class BallPhysicsFrame {
  final int tick;
  final double time;
  final double x;
  final double y;
  final double vx;
  final double vy;
  final double ringAngle;
  final int bounces;
  final double multiplier;
  final bool isEscaped;
  final bool bouncedThisTick;
  final bool escapedThisTick;
  final double? impactAngle;
  final double ringRadius;
  final double gapAngle;

  const BallPhysicsFrame({
    required this.tick,
    required this.time,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.ringAngle,
    required this.bounces,
    required this.multiplier,
    required this.isEscaped,
    this.bouncedThisTick = false,
    this.escapedThisTick = false,
    this.impactAngle,
    this.ringRadius = 145.0,
    this.gapAngle = 0.87,
  });

  Map<String, dynamic> toJson() => {
        'tick': tick,
        'time': time,
        'x': x,
        'y': y,
        'vx': vx,
        'vy': vy,
        'ringAngle': ringAngle,
        'bounces': bounces,
        'multiplier': multiplier,
        'isEscaped': isEscaped,
        'bouncedThisTick': bouncedThisTick,
        'escapedThisTick': escapedThisTick,
        if (impactAngle != null) 'impactAngle': impactAngle,
        'ringRadius': ringRadius,
        'gapAngle': gapAngle,
      };

  factory BallPhysicsFrame.fromJson(Map<String, dynamic> json) {
    return BallPhysicsFrame(
      tick: (json['tick'] as num?)?.toInt() ?? 0,
      time: (json['time'] as num?)?.toDouble() ?? 0,
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      vx: (json['vx'] as num?)?.toDouble() ?? 0,
      vy: (json['vy'] as num?)?.toDouble() ?? 0,
      ringAngle: (json['ringAngle'] as num?)?.toDouble() ?? 0,
      bounces: (json['bounces'] as num?)?.toInt() ?? 0,
      multiplier: (json['multiplier'] as num?)?.toDouble() ?? 1,
      isEscaped: json['isEscaped'] as bool? ?? false,
      bouncedThisTick: json['bouncedThisTick'] as bool? ?? false,
      escapedThisTick: json['escapedThisTick'] as bool? ?? false,
      impactAngle: (json['impactAngle'] as num?)?.toDouble(),
      ringRadius: (json['ringRadius'] as num?)?.toDouble() ?? 145,
      gapAngle: (json['gapAngle'] as num?)?.toDouble() ?? 0.87,
    );
  }
}

/// Complete simulation outcome and trajectory data
class BallEscapeSimulationResult {
  final List<BallPhysicsFrame> frames;
  final int totalBounces;
  final double finalMultiplier;
  final bool isWin;
  final double finalX;
  final double finalY;
  final String serverSeed;
  final BallEscapeDifficulty difficulty;
  final double durationSeconds;

  const BallEscapeSimulationResult({
    required this.frames,
    required this.totalBounces,
    required this.finalMultiplier,
    required this.isWin,
    required this.finalX,
    required this.finalY,
    required this.serverSeed,
    required this.difficulty,
    required this.durationSeconds,
  });

  Map<String, dynamic> toJson() => {
        'totalBounces': totalBounces,
        'finalMultiplier': finalMultiplier,
        'isWin': isWin,
        'finalX': finalX,
        'finalY': finalY,
        'serverSeed': serverSeed,
        'difficulty': difficulty.name,
        'durationSeconds': durationSeconds,
        'framesCount': frames.length,
      };
}

/// UI State of the Ball Escape Game
enum BallEscapeGameStatus {
  idle,
  playing,
  finished,
}

/// Historical round outcome
class BallEscapeHistoryRecord {
  final int roundId;
  final double bet;
  final double multiplier;
  final double payout;
  final bool isWin;
  final BallEscapeDifficulty difficulty;
  final DateTime timestamp;

  const BallEscapeHistoryRecord({
    required this.roundId,
    required this.bet,
    required this.multiplier,
    required this.payout,
    required this.isWin,
    required this.difficulty,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'roundId': roundId,
        'bet': bet,
        'multiplier': multiplier,
        'payout': payout,
        'isWin': isWin,
        'difficulty': difficulty.name,
        'timestamp': timestamp.toIso8601String(),
      };
}
