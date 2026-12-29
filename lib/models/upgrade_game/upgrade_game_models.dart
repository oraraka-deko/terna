import 'package:terna/models/gifts/gift_item.dart';





/// Spin result from upgrade attempt.
class UpgradeSpinResult {
  final bool won;
  final double rollPercentile; // 0.0 - 100.0
  final double winChancePercent; // calculated win chance
  final GiftItem? grantedGift;
  final List<GiftItem> consumedGifts;
  final double consumedTon;
  final int consumedStars;
  final String? clientSeed;
  final int nonce;

  const UpgradeSpinResult({
    required this.won,
    required this.rollPercentile,
    required this.winChancePercent,
    this.grantedGift,
    this.consumedGifts = const [],
    this.consumedTon = 0,
    this.consumedStars = 0,
    this.clientSeed,
    this.nonce = 1,
  });
}

