import 'package:terna/models/assets_type.dart';
import 'package:terna/models/gifts/gift_item.dart';
import 'package:terna/models/inventory/user_inventory.dart';

/// One tile on the horizontal lucky-buy reel strip.
class LuckyReelTile {
  final String giftId;
  final String name;
  final int priceStars;
  final double floorGram;
  final bool isFailure;

  const LuckyReelTile({
    required this.giftId,
    required this.name,
    this.priceStars = 0,
    this.floorGram = 0,
    this.isFailure = false,
  });

  factory LuckyReelTile.product(GiftItem gift) {
    return LuckyReelTile(
      giftId: gift.giftId,
      name: gift.name,
      priceStars: gift.priceStars,
      floorGram: gift.priceGram,
      isFailure: false,
    );
  }

  static const LuckyReelTile failure = LuckyReelTile(
    giftId: '',
    name: 'Empty',
    isFailure: true,
  );

  factory LuckyReelTile.fromJson(Map<String, dynamic> json) {
    return LuckyReelTile(
      giftId: json['giftId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      priceStars: (json['priceStars'] as num?)?.toInt() ?? 0,
      floorGram: (json['floorGram'] as num?)?.toDouble() ?? 0,
      isFailure: json['isFailure'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'giftId': giftId,
        'name': name,
        'priceStars': priceStars,
        'floorGram': floorGram,
        'isFailure': isFailure,
      };
}

class LuckyBuySpinRequest {
  final GiftItem targetGift;
  final int winChancePercent;
  final Currency currency;
  final bool isDemo;
  final String clientSeed;
  final int nonce;

  const LuckyBuySpinRequest({
    required this.targetGift,
    required this.winChancePercent,
    required this.currency,
    this.isDemo = false,
    this.clientSeed = 'lucky_roulette',
    this.nonce = 1,
  });
}

/// Server / engine response consumed by [LuckyRouletteModal] for animation + UI.
class LuckyBuySpinResult {
  final bool success;
  final bool won;
  final double rollPercentile;
  final int winIndex;
  final List<LuckyReelTile> reelStrip;
  final double spinCost;
  final int clampedChance;
  final UserInventory? updatedInventory;
  final String? errorMessage;

  const LuckyBuySpinResult({
    required this.success,
    this.won = false,
    this.rollPercentile = 0,
    this.winIndex = 75,
    this.reelStrip = const [],
    this.spinCost = 0,
    this.clampedChance = 38,
    this.updatedInventory,
    this.errorMessage,
  });

  factory LuckyBuySpinResult.failure(String message) {
    return LuckyBuySpinResult(success: false, errorMessage: message);
  }
}