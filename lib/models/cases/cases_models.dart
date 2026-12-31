enum CaseRewardType { gift, gram, stars }

class CaseDropItem {
  final String id;
  final String name;
  final String? giftId;
  final CaseRewardType rewardType;
  final int starsValue;
  final double gramValue;
  final int weight;
  final int visualFrequency;
  final bool isTeaser;
  final String rarity;
  final int colorValue;

  const CaseDropItem({
    required this.id,
    required this.name,
    this.giftId,
    this.rewardType = CaseRewardType.gift,
    this.starsValue = 0,
    this.gramValue = 0,
    this.weight = 1,
    this.visualFrequency = 3,
    this.isTeaser = false,
    this.rarity = 'common',
    this.colorValue = 0xFF94A3B8,
  });
}

class CasePreset {
  final String id;
  final String name;
  final String description;
  final int priceStars;
  final double priceGram;
  final bool isFree;
  final int colorValue;
  final String? featuredGiftId;
  final List<CaseDropItem> pool;

  const CasePreset({
    required this.id,
    required this.name,
    required this.description,
    required this.priceStars,
    required this.priceGram,
    this.isFree = false,
    this.colorValue = 0xFFA855F7,
    this.featuredGiftId,
    required this.pool,
  });
}

class CaseOpenResult {
  final bool success;
  final CaseDropItem? wonItem;
  final int winIndex;
  final List<CaseDropItem> reelStrip;
  final String? errorMessage;

  const CaseOpenResult({
    required this.success,
    this.wonItem,
    this.winIndex = 75,
    this.reelStrip = const [],
    this.errorMessage,
  });

  factory CaseOpenResult.failure(String message) =>
      CaseOpenResult(success: false, errorMessage: message);
}