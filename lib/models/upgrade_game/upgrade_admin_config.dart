/// Admin-ready Upgrade math config.
class UpgradeAdminConfig {
  final double houseEdge;
  final double minMultiplier;
  final double maxWinChancePercent;

  const UpgradeAdminConfig({
    this.houseEdge = 0.05,
    this.minMultiplier = 1.03,
    this.maxWinChancePercent = 66.6,
  });

  double get displayRtpPercent => 100.0 / (1.0 + houseEdge);

  UpgradeAdminConfig copyWith({
    double? houseEdge,
    double? minMultiplier,
    double? maxWinChancePercent,
  }) {
    return UpgradeAdminConfig(
      houseEdge: houseEdge ?? this.houseEdge,
      minMultiplier: minMultiplier ?? this.minMultiplier,
      maxWinChancePercent: maxWinChancePercent ?? this.maxWinChancePercent,
    );
  }

  UpgradeAdminConfig withRtpTarget(double targetRtpPercent) {
    final rtp = targetRtpPercent.clamp(50.0, 99.5);
    return copyWith(
      houseEdge: double.parse(((100.0 / rtp) - 1.0).toStringAsFixed(4)),
    );
  }

  Map<String, dynamic> toJson() => {
        'houseEdge': houseEdge,
        'minMultiplier': minMultiplier,
        'maxWinChancePercent': maxWinChancePercent,
      };

  factory UpgradeAdminConfig.fromJson(Map<String, dynamic> json) {
    const d = UpgradeAdminConfig();
    return UpgradeAdminConfig(
      houseEdge: (json['houseEdge'] as num?)?.toDouble() ?? d.houseEdge,
      minMultiplier:
          (json['minMultiplier'] as num?)?.toDouble() ?? d.minMultiplier,
      maxWinChancePercent: (json['maxWinChancePercent'] as num?)?.toDouble() ??
          d.maxWinChancePercent,
    );
  }
}
