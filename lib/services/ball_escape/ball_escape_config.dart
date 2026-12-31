import 'dart:convert';
import 'dart:math' as math;

import 'package:terna/models/ball_escape/ball_escape_models.dart';

/// Complete, JSON-serializable configuration for the Ball Escape engine.
/// Admin panel edits this model, saves it to Firestore/backend, and passes it
/// directly into [BallEscapeEngine.simulate].
class BallEscapeConfig {
  /// Version tag embedded in every round proof JSON for reproducible audits.
  final String configVersion;

  // --- Arena & Geometry ---
  final double virtualWidth;
  final double virtualHeight;
  final double centerX;
  final double centerY;
  final double baseRingRadius;
  final double arcThickness;
  final double ballRadius;
  final double floorY;

  // --- Core Physics ---
  final double gravity;
  final double dt;
  final int maxTicks;
  final double wallRestitutionX;
  final double wallRestitutionY;
  final double outerRingRestitution;
  final double endCapRestitution;
  final double minInitialVx;
  final double maxInitialVx;
  final double minInitialVxAbs;
  final double minInitialVy;
  final double maxInitialVy;

  // --- Ring Bounce Energy ---
  final double innerRestitutionBase;
  final double innerRestitutionSlope;
  final double innerRestitutionMax;
  final double innerRestitutionTop;
  final double upwardKickBase;
  final double upwardKickSlope;
  final double upwardKickBounceBonusPerBounce;
  final double upwardKickBounceBonusMax;
  final double tangentialSpinFactor;

  // --- Dynamic Ring Morphing ---
  final double morphLerpRate;
  final List<MorphStage> morphMode0;
  final List<MorphStage> morphMode1;
  final List<MorphStage> morphMode2;

  // --- Difficulty / Payout / Win Zone Overrides ---
  /// Optional override for difficulty's splitX (0..virtualWidth).
  /// When null, uses [BallEscapeDifficulty.splitX].
  final double? overrideSplitX;
  final double? overrideGapAngleRad;
  final double? overrideRingAngularSpeed;
  final double? overrideBounceStep;

  // --- RTP / House Edge Metadata ---
  /// Target Return-to-Player percentage (e.g., 94.0 means 6% house edge).
  final double targetRtpPercent;

  /// Target win probability percentage (0..100). Used by admin shortcuts.
  final double targetWinChancePercent;

  const BallEscapeConfig({
    this.configVersion = '1.0.0',
    this.virtualWidth = 400.0,
    this.virtualHeight = 480.0,
    this.centerX = 200.0,
    this.centerY = 220.0,
    this.baseRingRadius = 145.0,
    this.arcThickness = 12.0,
    this.ballRadius = 10.0,
    this.floorY = 468.0,
    this.gravity = 360.0,
    this.dt = 1.0 / 120.0,
    this.maxTicks = 3600,
    this.wallRestitutionX = 0.88,
    this.wallRestitutionY = 0.85,
    this.outerRingRestitution = 0.88,
    this.endCapRestitution = 1.02,
    this.minInitialVx = -85.0,
    this.maxInitialVx = 85.0,
    this.minInitialVxAbs = 22.0,
    this.minInitialVy = -70.0,
    this.maxInitialVy = -15.0,
    this.innerRestitutionBase = 1.03,
    this.innerRestitutionSlope = 0.07,
    this.innerRestitutionMax = 1.10,
    this.innerRestitutionTop = 0.98,
    this.upwardKickBase = 60.0,
    this.upwardKickSlope = 45.0,
    this.upwardKickBounceBonusPerBounce = 12.0,
    this.upwardKickBounceBonusMax = 55.0,
    this.tangentialSpinFactor = 0.09,
    this.morphLerpRate = 0.007,
    this.morphMode0 = const [
      MorphStage(radiusFactor: 1.05, gapFactor: 1.15),
      MorphStage(radiusFactor: 1.09, gapFactor: 1.30),
      MorphStage(radiusFactor: 0.95, gapFactor: 0.88),
    ],
    this.morphMode1 = const [
      MorphStage(radiusFactor: 0.94, gapFactor: 0.86),
      MorphStage(radiusFactor: 1.08, gapFactor: 1.25),
      MorphStage(radiusFactor: 0.95, gapFactor: 0.88),
    ],
    this.morphMode2 = const [
      MorphStage(radiusFactor: 1.07, gapFactor: 1.22),
      MorphStage(radiusFactor: 0.95, gapFactor: 0.88),
      MorphStage(radiusFactor: 1.06, gapFactor: 1.18),
    ],
    this.overrideSplitX,
    this.overrideGapAngleRad,
    this.overrideRingAngularSpeed,
    this.overrideBounceStep,
    this.targetRtpPercent = 95.0,
    this.targetWinChancePercent = 50.0,
  });

  /// Default config that reproduces your original hard-coded physics 1:1.
  factory BallEscapeConfig.defaults() => const BallEscapeConfig();

  // ===========================================================================
  // EASY RTP % & WIN-RATE SHORTCUTS FOR ADMIN PANEL
  // ===========================================================================

  /// Shortcut: Configure win zone (`splitX`) and `bounceStep` directly from
  /// desired **RTP %** (e.g. `94.0`) and **estimated average bounces**.
  ///
  /// Math:
  ///   RTP = P(win) * E[multiplier]
  ///   where P(win) ≈ splitX / virtualWidth
  ///   and   E[multiplier] ≈ 1.0 + expectedBounces * bounceStep
  ///
  /// Pass [winChancePercent] if you want to lock the win rate and let the
  /// helper solve for `bounceStep`; otherwise pass [expectedBounces] and it
  /// solves for `splitX`.
  BallEscapeConfig withRtpPercent({
    required double rtpPercent,
    double? winChancePercent,
    double expectedBounces = 5.0,
  }) {
    final safeRtp = rtpPercent.clamp(10.0, 120.0);
    final rtpRatio = safeRtp / 100.0;

    if (winChancePercent != null) {
      // Lock win chance -> compute splitX and solve for bounceStep
      final pWin = (winChancePercent.clamp(1.0, 99.0)) / 100.0;
      final newSplitX = (virtualWidth * pWin).clamp(20.0, virtualWidth - 20.0);
      final targetAvgMult = rtpRatio / pWin;
      final solvedBounceStep = math.max(
        0.01,
        (targetAvgMult - 1.0) / math.max(1.0, expectedBounces),
      );

      return copyWith(
        targetRtpPercent: safeRtp,
        targetWinChancePercent: pWin * 100.0,
        overrideSplitX: _round4(newSplitX),
        overrideBounceStep: _round4(solvedBounceStep),
      );
    } else {
      // Lock bounceStep (use current override or default 0.15) -> solve splitX
      final currentStep = overrideBounceStep ?? 0.15;
      final avgMult = 1.0 + expectedBounces * currentStep;
      final solvedPWin = (rtpRatio / avgMult).clamp(0.05, 0.95);
      final newSplitX = (virtualWidth * solvedPWin).clamp(20.0, virtualWidth - 20.0);

      return copyWith(
        targetRtpPercent: safeRtp,
        targetWinChancePercent: _round4(solvedPWin * 100.0),
        overrideSplitX: _round4(newSplitX),
      );
    }
  }

  /// Shortcut: Set **Win Chance %** directly by adjusting `splitX`.
  /// Automatically keeps `targetWinChancePercent` in sync.
  BallEscapeConfig withWinChancePercent(double winChancePercent) {
    final clamped = winChancePercent.clamp(1.0, 99.0);
    return copyWith(
      targetWinChancePercent: clamped,
      overrideSplitX: _round4(virtualWidth * (clamped / 100.0)),
    );
  }

  static double _round4(double v) => (v * 10000).round() / 10000;

  BallEscapeConfig copyWith({
    String? configVersion,
    double? virtualWidth,
    double? virtualHeight,
    double? centerX,
    double? centerY,
    double? baseRingRadius,
    double? arcThickness,
    double? ballRadius,
    double? floorY,
    double? gravity,
    double? dt,
    int? maxTicks,
    double? wallRestitutionX,
    double? wallRestitutionY,
    double? outerRingRestitution,
    double? endCapRestitution,
    double? minInitialVx,
    double? maxInitialVx,
    double? minInitialVxAbs,
    double? minInitialVy,
    double? maxInitialVy,
    double? innerRestitutionBase,
    double? innerRestitutionSlope,
    double? innerRestitutionMax,
    double? innerRestitutionTop,
    double? upwardKickBase,
    double? upwardKickSlope,
    double? upwardKickBounceBonusPerBounce,
    double? upwardKickBounceBonusMax,
    double? tangentialSpinFactor,
    double? morphLerpRate,
    List<MorphStage>? morphMode0,
    List<MorphStage>? morphMode1,
    List<MorphStage>? morphMode2,
    double? overrideSplitX,
    double? overrideGapAngleRad,
    double? overrideRingAngularSpeed,
    double? overrideBounceStep,
    double? targetRtpPercent,
    double? targetWinChancePercent,
  }) {
    return BallEscapeConfig(
      configVersion: configVersion ?? this.configVersion,
      virtualWidth: virtualWidth ?? this.virtualWidth,
      virtualHeight: virtualHeight ?? this.virtualHeight,
      centerX: centerX ?? this.centerX,
      centerY: centerY ?? this.centerY,
      baseRingRadius: baseRingRadius ?? this.baseRingRadius,
      arcThickness: arcThickness ?? this.arcThickness,
      ballRadius: ballRadius ?? this.ballRadius,
      floorY: floorY ?? this.floorY,
      gravity: gravity ?? this.gravity,
      dt: dt ?? this.dt,
      maxTicks: maxTicks ?? this.maxTicks,
      wallRestitutionX: wallRestitutionX ?? this.wallRestitutionX,
      wallRestitutionY: wallRestitutionY ?? this.wallRestitutionY,
      outerRingRestitution: outerRingRestitution ?? this.outerRingRestitution,
      endCapRestitution: endCapRestitution ?? this.endCapRestitution,
      minInitialVx: minInitialVx ?? this.minInitialVx,
      maxInitialVx: maxInitialVx ?? this.maxInitialVx,
      minInitialVxAbs: minInitialVxAbs ?? this.minInitialVxAbs,
      minInitialVy: minInitialVy ?? this.minInitialVy,
      maxInitialVy: maxInitialVy ?? this.maxInitialVy,
      innerRestitutionBase: innerRestitutionBase ?? this.innerRestitutionBase,
      innerRestitutionSlope: innerRestitutionSlope ?? this.innerRestitutionSlope,
      innerRestitutionMax: innerRestitutionMax ?? this.innerRestitutionMax,
      innerRestitutionTop: innerRestitutionTop ?? this.innerRestitutionTop,
      upwardKickBase: upwardKickBase ?? this.upwardKickBase,
      upwardKickSlope: upwardKickSlope ?? this.upwardKickSlope,
      upwardKickBounceBonusPerBounce:
          upwardKickBounceBonusPerBounce ?? this.upwardKickBounceBonusPerBounce,
      upwardKickBounceBonusMax:
          upwardKickBounceBonusMax ?? this.upwardKickBounceBonusMax,
      tangentialSpinFactor: tangentialSpinFactor ?? this.tangentialSpinFactor,
      morphLerpRate: morphLerpRate ?? this.morphLerpRate,
      morphMode0: morphMode0 ?? this.morphMode0,
      morphMode1: morphMode1 ?? this.morphMode1,
      morphMode2: morphMode2 ?? this.morphMode2,
      overrideSplitX: overrideSplitX ?? this.overrideSplitX,
      overrideGapAngleRad: overrideGapAngleRad ?? this.overrideGapAngleRad,
      overrideRingAngularSpeed:
          overrideRingAngularSpeed ?? this.overrideRingAngularSpeed,
      overrideBounceStep: overrideBounceStep ?? this.overrideBounceStep,
      targetRtpPercent: targetRtpPercent ?? this.targetRtpPercent,
      targetWinChancePercent:
          targetWinChancePercent ?? this.targetWinChancePercent,
    );
  }

  Map<String, dynamic> toJson() => {
        'configVersion': configVersion,
        'virtualWidth': virtualWidth,
        'virtualHeight': virtualHeight,
        'centerX': centerX,
        'centerY': centerY,
        'baseRingRadius': baseRingRadius,
        'arcThickness': arcThickness,
        'ballRadius': ballRadius,
        'floorY': floorY,
        'gravity': gravity,
        'dt': dt,
        'maxTicks': maxTicks,
        'wallRestitutionX': wallRestitutionX,
        'wallRestitutionY': wallRestitutionY,
        'outerRingRestitution': outerRingRestitution,
        'endCapRestitution': endCapRestitution,
        'minInitialVx': minInitialVx,
        'maxInitialVx': maxInitialVx,
        'minInitialVxAbs': minInitialVxAbs,
        'minInitialVy': minInitialVy,
        'maxInitialVy': maxInitialVy,
        'innerRestitutionBase': innerRestitutionBase,
        'innerRestitutionSlope': innerRestitutionSlope,
        'innerRestitutionMax': innerRestitutionMax,
        'innerRestitutionTop': innerRestitutionTop,
        'upwardKickBase': upwardKickBase,
        'upwardKickSlope': upwardKickSlope,
        'upwardKickBounceBonusPerBounce': upwardKickBounceBonusPerBounce,
        'upwardKickBounceBonusMax': upwardKickBounceBonusMax,
        'tangentialSpinFactor': tangentialSpinFactor,
        'morphLerpRate': morphLerpRate,
        'morphMode0': morphMode0.map((e) => e.toJson()).toList(),
        'morphMode1': morphMode1.map((e) => e.toJson()).toList(),
        'morphMode2': morphMode2.map((e) => e.toJson()).toList(),
        'overrideSplitX': overrideSplitX,
        'overrideGapAngleRad': overrideGapAngleRad,
        'overrideRingAngularSpeed': overrideRingAngularSpeed,
        'overrideBounceStep': overrideBounceStep,
        'targetRtpPercent': targetRtpPercent,
        'targetWinChancePercent': targetWinChancePercent,
      };

  factory BallEscapeConfig.fromJson(Map<String, dynamic> json) {
    final d = BallEscapeConfig.defaults();
    double readDouble(String k, double fallback) =>
        (json[k] as num?)?.toDouble() ?? fallback;
   List<MorphStage> readStages(String k, List<MorphStage> fallback) {
      final raw = json[k];
      if (raw is List) {
        final stages = <MorphStage>[];
        for (final item in raw) {
          if (item is Map) {
            stages.add(
              MorphStage.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
        return stages.isNotEmpty ? stages : fallback;
      }
      return fallback;
    }

    return BallEscapeConfig(
      configVersion: json['configVersion'] as String? ?? d.configVersion,
      virtualWidth: readDouble('virtualWidth', d.virtualWidth),
      virtualHeight: readDouble('virtualHeight', d.virtualHeight),
      centerX: readDouble('centerX', d.centerX),
      centerY: readDouble('centerY', d.centerY),
      baseRingRadius: readDouble('baseRingRadius', d.baseRingRadius),
      arcThickness: readDouble('arcThickness', d.arcThickness),
      ballRadius: readDouble('ballRadius', d.ballRadius),
      floorY: readDouble('floorY', d.floorY),
      gravity: readDouble('gravity', d.gravity),
      dt: readDouble('dt', d.dt),
      maxTicks: (json['maxTicks'] as num?)?.toInt() ?? d.maxTicks,
      wallRestitutionX: readDouble('wallRestitutionX', d.wallRestitutionX),
      wallRestitutionY: readDouble('wallRestitutionY', d.wallRestitutionY),
      outerRingRestitution:
          readDouble('outerRingRestitution', d.outerRingRestitution),
      endCapRestitution: readDouble('endCapRestitution', d.endCapRestitution),
      minInitialVx: readDouble('minInitialVx', d.minInitialVx),
      maxInitialVx: readDouble('maxInitialVx', d.maxInitialVx),
      minInitialVxAbs: readDouble('minInitialVxAbs', d.minInitialVxAbs),
      minInitialVy: readDouble('minInitialVy', d.minInitialVy),
      maxInitialVy: readDouble('maxInitialVy', d.maxInitialVy),
      innerRestitutionBase:
          readDouble('innerRestitutionBase', d.innerRestitutionBase),
      innerRestitutionSlope:
          readDouble('innerRestitutionSlope', d.innerRestitutionSlope),
      innerRestitutionMax:
          readDouble('innerRestitutionMax', d.innerRestitutionMax),
      innerRestitutionTop:
          readDouble('innerRestitutionTop', d.innerRestitutionTop),
      upwardKickBase: readDouble('upwardKickBase', d.upwardKickBase),
      upwardKickSlope: readDouble('upwardKickSlope', d.upwardKickSlope),
      upwardKickBounceBonusPerBounce: readDouble(
          'upwardKickBounceBonusPerBounce', d.upwardKickBounceBonusPerBounce),
      upwardKickBounceBonusMax:
          readDouble('upwardKickBounceBonusMax', d.upwardKickBounceBonusMax),
      tangentialSpinFactor:
          readDouble('tangentialSpinFactor', d.tangentialSpinFactor),
      morphLerpRate: readDouble('morphLerpRate', d.morphLerpRate),
      morphMode0: readStages('morphMode0', d.morphMode0),
      morphMode1: readStages('morphMode1', d.morphMode1),
      morphMode2: readStages('morphMode2', d.morphMode2),
      overrideSplitX: (json['overrideSplitX'] as num?)?.toDouble(),
      overrideGapAngleRad: (json['overrideGapAngleRad'] as num?)?.toDouble(),
      overrideRingAngularSpeed:
          (json['overrideRingAngularSpeed'] as num?)?.toDouble(),
      overrideBounceStep: (json['overrideBounceStep'] as num?)?.toDouble(),
      targetRtpPercent: readDouble('targetRtpPercent', d.targetRtpPercent),
      targetWinChancePercent:
          readDouble('targetWinChancePercent', d.targetWinChancePercent),
    );
  }

  String toPrettyJsonString() =>
      const JsonEncoder.withIndent('  ').convert(toJson());
}

class MorphStage {
  final double radiusFactor;
  final double gapFactor;

  const MorphStage({required this.radiusFactor, required this.gapFactor});

  Map<String, dynamic> toJson() => {
        'radiusFactor': radiusFactor,
        'gapFactor': gapFactor,
      };

  factory MorphStage.fromJson(Map<String, dynamic> json) => MorphStage(
        radiusFactor: (json['radiusFactor'] as num?)?.toDouble() ?? 1.0,
        gapFactor: (json['gapFactor'] as num?)?.toDouble() ?? 1.0,
      );
}