/// Admin-ready Territory / Arena Hockey config.
class TerritoryAdminConfig {
  final double houseRakePercent;
  final int bettingMs;
  final double displayRtpPercent;

  const TerritoryAdminConfig({
    this.houseRakePercent = 0,
    this.bettingMs = 15000,
    this.displayRtpPercent = 100,
  });

  TerritoryAdminConfig copyWith({
    double? houseRakePercent,
    int? bettingMs,
    double? displayRtpPercent,
  }) {
    return TerritoryAdminConfig(
      houseRakePercent: houseRakePercent ?? this.houseRakePercent,
      bettingMs: bettingMs ?? this.bettingMs,
      displayRtpPercent: displayRtpPercent ?? this.displayRtpPercent,
    );
  }

  TerritoryAdminConfig withRtpTarget(double targetRtpPercent) {
    final rtp = targetRtpPercent.clamp(50.0, 100.0);
    return copyWith(
      displayRtpPercent: rtp,
      houseRakePercent: double.parse((100.0 - rtp).toStringAsFixed(2)),
    );
  }

  Map<String, dynamic> toJson() => {
        'houseRakePercent': houseRakePercent,
        'bettingMs': bettingMs,
        'displayRtpPercent': displayRtpPercent,
      };

  factory TerritoryAdminConfig.fromJson(Map<String, dynamic> json) {
    const d = TerritoryAdminConfig();
    return TerritoryAdminConfig(
      houseRakePercent:
          (json['houseRakePercent'] as num?)?.toDouble() ?? d.houseRakePercent,
      bettingMs: (json['bettingMs'] as num?)?.toInt() ?? d.bettingMs,
      displayRtpPercent: (json['displayRtpPercent'] as num?)?.toDouble() ??
          d.displayRtpPercent,
    );
  }
}
