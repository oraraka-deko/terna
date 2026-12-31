import 'dart:convert';

/// A single virtual action or engine step (no wall-clock time needed).
class ReplayStepEvent {
  final String type; // e.g. 'spin_start', 'tumble', 'free_spin', 'tile_reveal'
  final int delayMs; // relative delay before playing this step
  final Map<String, dynamic> payload;

  const ReplayStepEvent({
    required this.type,
    required this.delayMs,
    this.payload = const {},
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'delayMs': delayMs,
        'payload': payload,
      };

  factory ReplayStepEvent.fromJson(Map<String, dynamic> json) => ReplayStepEvent(
        type: json['type'] as String? ?? 'step',
        delayMs: (json['delayMs'] as num?)?.toInt() ?? 250,
        payload: Map<String, dynamic>.from((json['payload'] as Map?) ?? {}),
      );
}

/// Exportable replay + proof bundle for leaderboards, Big Wins Live, or audits.
class GameReplayRecord {
  final String gameId; // 'giftfall', 'mines', 'ball_escape'
  final String roundId;
  final String serverSeedHash;
  final String clientSeed;
  final int nonce;
  final double bet;
  final double winAmount;
  final double multiplier;
  final String proofHash;
  final List<ReplayStepEvent> steps;

  const GameReplayRecord({
    required this.gameId,
    required this.roundId,
    required this.serverSeedHash,
    required this.clientSeed,
    required this.nonce,
    required this.bet,
    required this.winAmount,
    required this.multiplier,
    required this.proofHash,
    required this.steps,
  });

  bool get isLegendary => multiplier >= 5.0;

  Map<String, dynamic> toJson() => {
        'gameId': gameId,
        'roundId': roundId,
        'serverSeedHash': serverSeedHash,
        'clientSeed': clientSeed,
        'nonce': nonce,
        'bet': bet,
        'winAmount': winAmount,
        'multiplier': multiplier,
        'isLegendary': isLegendary,
        'proofHash': proofHash,
        'steps': steps.map((s) => s.toJson()).toList(),
      };

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory GameReplayRecord.fromJson(Map<String, dynamic> json) =>
      GameReplayRecord(
        gameId: json['gameId'] as String? ?? 'unknown',
        roundId: json['roundId'] as String? ?? '',
        serverSeedHash: json['serverSeedHash'] as String? ?? '',
        clientSeed: json['clientSeed'] as String? ?? '',
        nonce: (json['nonce'] as num?)?.toInt() ?? 0,
        bet: (json['bet'] as num?)?.toDouble() ?? 0,
        winAmount: (json['winAmount'] as num?)?.toDouble() ?? 0,
        multiplier: (json['multiplier'] as num?)?.toDouble() ?? 0,
        proofHash: json['proofHash'] as String? ?? '',
        steps: ((json['steps'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => ReplayStepEvent.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}
