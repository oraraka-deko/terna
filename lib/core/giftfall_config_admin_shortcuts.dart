import 'package:terna/models/giftfall/giftfall_models.dart';

/// Easy Admin shortcuts for GiftfallConfig RTP % & win-feel tuning.
extension GiftfallConfigAdminShortcuts on GiftfallConfig {
  /// Scales volatility weight multipliers and boost/buy pricing toward a target RTP %.
  /// Note: Always run a Monte Carlo check (e.g. 5,000 spins) in Admin before publishing.
  GiftfallConfig withRtpTarget({
    required double targetRtpPercent,
    double winRateBias =
        1.0, // >1 favors more frequent small wins; <1 favors rarer big hits
  }) {
    final factor = (targetRtpPercent / 96.0).clamp(0.5, 1.15);
    final updatedVol = <String, Map<String, double>>{};

    volatilityWeightScale.forEach((volKey, tierMap) {
      final nextTier = <String, double>{};
      tierMap.forEach((tier, weightScale) {
        final tierAdjust = switch (tier) {
          'low' => winRateBias,
          'high' || 'top' => 2.0 - winRateBias,
          _ => 1.0,
        };
        nextTier[tier] =
            double.parse((weightScale * factor * tierAdjust).toStringAsFixed(4));
      });
      updatedVol[volKey] = nextTier;
    });

    return copyWith(
      bonusBoostScatterWeightMultiplier: double.parse(
        (bonusBoostScatterWeightMultiplier * factor).toStringAsFixed(4),
      ),
      refillClusterBoost: double.parse(
        (refillClusterBoost * winRateBias.clamp(0.7, 1.5)).toStringAsFixed(4),
      ),
      volatilityWeightScale: updatedVol,
    );
  }
}
