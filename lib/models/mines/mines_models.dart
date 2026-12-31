/// Admin-ready Mines Arena math config.
class MinesConfig {
  final double houseEdge;
  final int defaultMineCount;
  final int timerSeconds;
  final List<int> starBets;
  final List<double> gramBets;

  const MinesConfig({
    this.houseEdge = 0.05,
    this.defaultMineCount = 3,
    this.timerSeconds = 300,
    this.starBets = const [1, 5, 10, 25, 50, 100],
    this.gramBets = const [0.1, 0.2, 0.5, 1, 2, 5],
  });

  double get displayRtpPercent => (1.0 - houseEdge) * 100.0;

  MinesConfig copyWith({
    double? houseEdge,
    int? defaultMineCount,
    int? timerSeconds,
    List<int>? starBets,
    List<double>? gramBets,
  }) {
    return MinesConfig(
      houseEdge: houseEdge ?? this.houseEdge,
      defaultMineCount: defaultMineCount ?? this.defaultMineCount,
      timerSeconds: timerSeconds ?? this.timerSeconds,
      starBets: starBets ?? this.starBets,
      gramBets: gramBets ?? this.gramBets,
    );
  }

  /// RTP % maps directly onto the cashout house edge.
  MinesConfig withRtpTarget(double targetRtpPercent) {
    final rtp = targetRtpPercent.clamp(50.0, 99.5);
    return copyWith(
      houseEdge: double.parse((1.0 - rtp / 100.0).toStringAsFixed(4)),
    );
  }

  Map<String, dynamic> toJson() => {
        'houseEdge': houseEdge,
        'defaultMineCount': defaultMineCount,
        'timerSeconds': timerSeconds,
        'starBets': starBets,
        'gramBets': gramBets,
      };

  factory MinesConfig.fromJson(Map<String, dynamic> json) {
    const d = MinesConfig();
    return MinesConfig(
      houseEdge: (json['houseEdge'] as num?)?.toDouble() ?? d.houseEdge,
      defaultMineCount:
          (json['defaultMineCount'] as num?)?.toInt() ?? d.defaultMineCount,
      timerSeconds: (json['timerSeconds'] as num?)?.toInt() ?? d.timerSeconds,
      starBets: ((json['starBets'] as List?) ?? d.starBets)
          .map((e) => (e as num).toInt())
          .toList(),
      gramBets: ((json['gramBets'] as List?) ?? d.gramBets)
          .map((e) => (e as num).toDouble())
          .toList(),
    );
  }
}
