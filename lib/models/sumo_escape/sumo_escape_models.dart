import 'dart:convert';
import 'dart:math' as math;

enum SumoMode { stars, gram, mixed }

enum SumoPhase {
  waiting,
  countdown,
  alerting,
  gateOpen,
  finished,
  cancelled,
}

enum SumoWall { top, right, bottom, left }

class SumoAdminConfig {
  final double starsUsdRate;
  final double starsDiscountOffset;
  final String tonGramEndpoint;
  final double gramUsdFallback;
  final double houseRakePercent;
  final double gateIntervalMinSec;
  final double gateIntervalMaxSec;
  final double gateAlertMinSec;
  final double gateAlertMaxSec;
  final double endgameWidenMin;
  final double endgameWidenMax;
  final double bounciness;
  final double launchImpulse;
  final double minSpeedFloor;
  final double antiStallImpulse;
  final double minRadiusPx;
  final double maxRadiusPx;
  final int waitCancelSec;
  final int countdownSec;
  final double longRoundSeconds;
  final double cornerRadius;
  final double arenaInset;
  final bool houseKeeperEnabled;
  final bool devNpcHarnessEnabled;
  final int npcHarnessCount;

  const SumoAdminConfig({
    this.starsUsdRate = 0.013,
    this.starsDiscountOffset = 0.001,
    this.tonGramEndpoint =
        'https://tonapi.io/v2/rates?tokens=ton&currencies=usd',
    this.gramUsdFallback = 5.0,
    this.houseRakePercent = 0.0,
    this.gateIntervalMinSec = 10,
    this.gateIntervalMaxSec = 15,
    this.gateAlertMinSec = 3,
    this.gateAlertMaxSec = 6,
    this.endgameWidenMin = 4 / 6,
    this.endgameWidenMax = 5 / 6,
    this.bounciness = 0.60,
    this.launchImpulse = 240,
    this.minSpeedFloor = 110,
    this.antiStallImpulse = 14,
    this.minRadiusPx = 8,
    this.maxRadiusPx = 28,
    this.waitCancelSec = 45,
    this.countdownSec = 15,
    this.longRoundSeconds = 55,
    this.cornerRadius = 36,
    this.arenaInset = 28,
    this.houseKeeperEnabled = true,
    this.devNpcHarnessEnabled = false,
    this.npcHarnessCount = 12,
  });

  double get starRate =>
      math.max(0.000001, starsUsdRate - starsDiscountOffset);

  /// Admin shortcut: house rake is the complement of displayed RTP %.
  SumoAdminConfig withRtpTarget(double targetRtpPercent) {
    final rtp = targetRtpPercent.clamp(50.0, 100.0);
    return copyWith(houseRakePercent: double.parse((100.0 - rtp).toStringAsFixed(2)));
  }

  SumoAdminConfig copyWith({
    double? starsUsdRate,
    double? starsDiscountOffset,
    String? tonGramEndpoint,
    double? gramUsdFallback,
    double? houseRakePercent,
    double? gateIntervalMinSec,
    double? gateIntervalMaxSec,
    double? gateAlertMinSec,
    double? gateAlertMaxSec,
    double? endgameWidenMin,
    double? endgameWidenMax,
    double? bounciness,
    double? launchImpulse,
    double? minSpeedFloor,
    double? antiStallImpulse,
    double? minRadiusPx,
    double? maxRadiusPx,
    int? waitCancelSec,
    int? countdownSec,
    double? longRoundSeconds,
    double? cornerRadius,
    double? arenaInset,
    bool? houseKeeperEnabled,
    bool? devNpcHarnessEnabled,
    int? npcHarnessCount,
  }) {
    return SumoAdminConfig(
      starsUsdRate: starsUsdRate ?? this.starsUsdRate,
      starsDiscountOffset: starsDiscountOffset ?? this.starsDiscountOffset,
      tonGramEndpoint: tonGramEndpoint ?? this.tonGramEndpoint,
      gramUsdFallback: gramUsdFallback ?? this.gramUsdFallback,
      houseRakePercent: houseRakePercent ?? this.houseRakePercent,
      gateIntervalMinSec: gateIntervalMinSec ?? this.gateIntervalMinSec,
      gateIntervalMaxSec: gateIntervalMaxSec ?? this.gateIntervalMaxSec,
      gateAlertMinSec: gateAlertMinSec ?? this.gateAlertMinSec,
      gateAlertMaxSec: gateAlertMaxSec ?? this.gateAlertMaxSec,
      endgameWidenMin: endgameWidenMin ?? this.endgameWidenMin,
      endgameWidenMax: endgameWidenMax ?? this.endgameWidenMax,
      bounciness: bounciness ?? this.bounciness,
      launchImpulse: launchImpulse ?? this.launchImpulse,
      minSpeedFloor: minSpeedFloor ?? this.minSpeedFloor,
      antiStallImpulse: antiStallImpulse ?? this.antiStallImpulse,
      minRadiusPx: minRadiusPx ?? this.minRadiusPx,
      maxRadiusPx: maxRadiusPx ?? this.maxRadiusPx,
      waitCancelSec: waitCancelSec ?? this.waitCancelSec,
      countdownSec: countdownSec ?? this.countdownSec,
      longRoundSeconds: longRoundSeconds ?? this.longRoundSeconds,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      arenaInset: arenaInset ?? this.arenaInset,
      houseKeeperEnabled: houseKeeperEnabled ?? this.houseKeeperEnabled,
      devNpcHarnessEnabled: devNpcHarnessEnabled ?? this.devNpcHarnessEnabled,
      npcHarnessCount: npcHarnessCount ?? this.npcHarnessCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'starsUsdRate': starsUsdRate,
        'starsDiscountOffset': starsDiscountOffset,
        'tonGramEndpoint': tonGramEndpoint,
        'gramUsdFallback': gramUsdFallback,
        'houseRakePercent': houseRakePercent,
        'gateIntervalMinSec': gateIntervalMinSec,
        'gateIntervalMaxSec': gateIntervalMaxSec,
        'gateAlertMinSec': gateAlertMinSec,
        'gateAlertMaxSec': gateAlertMaxSec,
        'endgameWidenMin': endgameWidenMin,
        'endgameWidenMax': endgameWidenMax,
        'bounciness': bounciness,
        'launchImpulse': launchImpulse,
        'minSpeedFloor': minSpeedFloor,
        'antiStallImpulse': antiStallImpulse,
        'minRadiusPx': minRadiusPx,
        'maxRadiusPx': maxRadiusPx,
        'waitCancelSec': waitCancelSec,
        'countdownSec': countdownSec,
        'longRoundSeconds': longRoundSeconds,
        'cornerRadius': cornerRadius,
        'arenaInset': arenaInset,
        'houseKeeperEnabled': houseKeeperEnabled,
        'devNpcHarnessEnabled': devNpcHarnessEnabled,
        'npcHarnessCount': npcHarnessCount,
      };

  factory SumoAdminConfig.fromJson(Map<String, dynamic> json) {
    double d(String key, double fallback) =>
        (json[key] as num?)?.toDouble() ?? fallback;
    int i(String key, int fallback) => (json[key] as num?)?.toInt() ?? fallback;
    return SumoAdminConfig(
      starsUsdRate: d('starsUsdRate', 0.013),
      starsDiscountOffset: d('starsDiscountOffset', 0.001),
      tonGramEndpoint: json['tonGramEndpoint'] as String? ??
          'https://tonapi.io/v2/rates?tokens=ton&currencies=usd',
      gramUsdFallback: d('gramUsdFallback', 5.0),
      houseRakePercent: d('houseRakePercent', 0.0),
      gateIntervalMinSec: d('gateIntervalMinSec', 10),
      gateIntervalMaxSec: d('gateIntervalMaxSec', 15),
      gateAlertMinSec: d('gateAlertMinSec', 3),
      gateAlertMaxSec: d('gateAlertMaxSec', 6),
      endgameWidenMin: d('endgameWidenMin', 4 / 6),
      endgameWidenMax: d('endgameWidenMax', 5 / 6),
      bounciness: d('bounciness', 0.60),
      launchImpulse: d('launchImpulse', 240),
      minSpeedFloor: d('minSpeedFloor', 110),
      antiStallImpulse: d('antiStallImpulse', 14),
      minRadiusPx: d('minRadiusPx', 8),
      maxRadiusPx: d('maxRadiusPx', 28),
      waitCancelSec: i('waitCancelSec', 45),
      countdownSec: i('countdownSec', 15),
      longRoundSeconds: d('longRoundSeconds', 55),
      cornerRadius: d('cornerRadius', 36),
      arenaInset: d('arenaInset', 28),
      houseKeeperEnabled: json['houseKeeperEnabled'] as bool? ?? true,
      devNpcHarnessEnabled: json['devNpcHarnessEnabled'] as bool? ?? false,
      npcHarnessCount: i('npcHarnessCount', 12),
    );
  }

  String encode() => jsonEncode(toJson());

  factory SumoAdminConfig.decode(String raw) =>
      SumoAdminConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

class SumoRatesSnapshot {
  final double starRate;
  final double gramRate;
  final String gramSource;
  final String fetchedAtIso;

  const SumoRatesSnapshot({
    required this.starRate,
    required this.gramRate,
    required this.gramSource,
    required this.fetchedAtIso,
  });

  Map<String, dynamic> toJson() => {
        'starRate': starRate,
        'gramRate': gramRate,
        'gramSource': gramSource,
        'fetchedAtIso': fetchedAtIso,
      };
}

class SumoEntry {
  final String playerId;
  final String name;
  final int colorValue;
  final int starsAmount;
  final double gramAmount;
  final double normalizedValue;
  final bool isLocal;
  final bool isNpc;
  final bool isHouseKeeper;
  final String avatarAssetPath;

  const SumoEntry({
    required this.playerId,
    required this.name,
    required this.colorValue,
    required this.starsAmount,
    required this.gramAmount,
    required this.normalizedValue,
    this.isLocal = false,
    this.isNpc = false,
    this.isHouseKeeper = false,
    this.avatarAssetPath = '',
  });

  SumoEntry copyWith({double? normalizedValue}) {
    return SumoEntry(
      playerId: playerId,
      name: name,
      colorValue: colorValue,
      starsAmount: starsAmount,
      gramAmount: gramAmount,
      normalizedValue: normalizedValue ?? this.normalizedValue,
      isLocal: isLocal,
      isNpc: isNpc,
      isHouseKeeper: isHouseKeeper,
      avatarAssetPath: avatarAssetPath,
    );
  }

  Map<String, dynamic> toJson() => {
        'playerId': playerId,
        'name': name,
        'colorValue': colorValue,
        'starsAmount': starsAmount,
        'gramAmount': gramAmount,
        'normalizedValue': normalizedValue,
        'isLocal': isLocal,
        'isNpc': isNpc,
        'isHouseKeeper': isHouseKeeper,
        'avatarAssetPath': avatarAssetPath,
      };

  factory SumoEntry.fromJson(Map<String, dynamic> json) {
    return SumoEntry(
      playerId: json['playerId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFFFFFFFF,
      starsAmount: (json['starsAmount'] as num?)?.toInt() ?? 0,
      gramAmount: (json['gramAmount'] as num?)?.toDouble() ?? 0,
      normalizedValue: (json['normalizedValue'] as num?)?.toDouble() ?? 0,
      isLocal: json['isLocal'] as bool? ?? false,
      isNpc: json['isNpc'] as bool? ?? false,
      isHouseKeeper: json['isHouseKeeper'] as bool? ?? false,
      avatarAssetPath: json['avatarAssetPath'] as String? ?? '',
    );
  }
}

class SumoBall {
  final String playerId;
  double x;
  double y;
  double vx;
  double vy;
  double radius;
  double mass;
  bool escaped;

  SumoBall({
    required this.playerId,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.mass,
    this.escaped = false,
  });

  Map<String, dynamic> toJson() => {
        'playerId': playerId,
        'x': x,
        'y': y,
        'vx': vx,
        'vy': vy,
        'radius': radius,
        'mass': mass,
        'escaped': escaped,
      };
}

class SumoGateOpening {
  final double startPerimeter;
  final double length;
  final SumoWall wall;
  final bool alerting;
  final bool open;

  const SumoGateOpening({
    required this.startPerimeter,
    required this.length,
    required this.wall,
    required this.alerting,
    required this.open,
  });

  Map<String, dynamic> toJson() => {
        'startPerimeter': startPerimeter,
        'length': length,
        'wall': wall.name,
        'alerting': alerting,
        'open': open,
      };
}

class SumoEscapeEvent {
  final int tick;
  final String playerId;
  final String wall;
  final double x;
  final double y;

  const SumoEscapeEvent({
    required this.tick,
    required this.playerId,
    required this.wall,
    required this.x,
    required this.y,
  });

  Map<String, dynamic> toJson() => {
        'tick': tick,
        'playerId': playerId,
        'wall': wall,
        'x': x,
        'y': y,
      };
}

class SumoRoundProof {
  final String roundId;
  final String serverSeed;
  final String serverSeedHash;
  final String mode;
  final SumoRatesSnapshot rates;
  final Map<String, dynamic> config;
  final List<Map<String, dynamic>> entries;
  final List<Map<String, dynamic>> gateSchedule;
  final List<Map<String, dynamic>> escapeLog;
  final String? winnerId;
  final int potStars;
  final double potGram;
  final String proofHash;

  const SumoRoundProof({
    required this.roundId,
    required this.serverSeed,
    required this.serverSeedHash,
    required this.mode,
    required this.rates,
    required this.config,
    required this.entries,
    required this.gateSchedule,
    required this.escapeLog,
    required this.winnerId,
    required this.potStars,
    required this.potGram,
    required this.proofHash,
  });

  Map<String, dynamic> toJson() => {
        'roundId': roundId,
        'serverSeed': serverSeed,
        'serverSeedHash': serverSeedHash,
        'mode': mode,
        'rates': rates.toJson(),
        'config': config,
        'entries': entries,
        'gateSchedule': gateSchedule,
        'escapeLog': escapeLog,
        'winnerId': winnerId,
        'potStars': potStars,
        'potGram': potGram,
        'proofHash': proofHash,
      };
}

double sumoNormalizedValue({
  required int starsAmount,
  required double gramAmount,
  required double starRate,
  required double gramRate,
}) {
  return starsAmount * starRate + gramAmount * gramRate;
}
