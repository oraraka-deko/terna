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

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'giftId': giftId,
        'rewardType': rewardType.name,
        'starsValue': starsValue,
        'gramValue': gramValue,
        'weight': weight,
        'visualFrequency': visualFrequency,
        'isTeaser': isTeaser,
        'rarity': rarity,
        'colorValue': colorValue,
      };

  factory CaseDropItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['rewardType'] as String? ?? 'gift';
    final type = CaseRewardType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => CaseRewardType.gift,
    );
    return CaseDropItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      giftId: json['giftId'] as String?,
      rewardType: type,
      starsValue: (json['starsValue'] as num?)?.toInt() ?? 0,
      gramValue: (json['gramValue'] as num?)?.toDouble() ?? 0,
      weight: (json['weight'] as num?)?.toInt() ?? 1,
      visualFrequency: (json['visualFrequency'] as num?)?.toInt() ?? 3,
      isTeaser: json['isTeaser'] as bool? ?? false,
      rarity: json['rarity'] as String? ?? 'common',
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF94A3B8,
    );
  }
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

  CasePreset copyWith({
    String? id,
    String? name,
    String? description,
    int? priceStars,
    double? priceGram,
    bool? isFree,
    int? colorValue,
    String? featuredGiftId,
    List<CaseDropItem>? pool,
  }) {
    return CasePreset(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      priceStars: priceStars ?? this.priceStars,
      priceGram: priceGram ?? this.priceGram,
      isFree: isFree ?? this.isFree,
      colorValue: colorValue ?? this.colorValue,
      featuredGiftId: featuredGiftId ?? this.featuredGiftId,
      pool: pool ?? this.pool,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'priceStars': priceStars,
        'priceGram': priceGram,
        'isFree': isFree,
        'colorValue': colorValue,
        'featuredGiftId': featuredGiftId,
        'pool': pool.map((e) => e.toJson()).toList(),
      };

  factory CasePreset.fromJson(Map<String, dynamic> json) {
    return CasePreset(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      priceStars: (json['priceStars'] as num?)?.toInt() ?? 0,
      priceGram: (json['priceGram'] as num?)?.toDouble() ?? 0,
      isFree: json['isFree'] as bool? ?? false,
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFFA855F7,
      featuredGiftId: json['featuredGiftId'] as String?,
      pool: ((json['pool'] as List?) ?? [])
          .map((e) => CaseDropItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  /// Lowers high-rarity weights when targeting a lower RTP, and vice versa.
  CasePreset withRtpTarget(double targetRtpPercent) {
    final factor = (targetRtpPercent / 92.0).clamp(0.5, 1.2);
    final nextPool = pool.map((item) {
      final rarityBoost = switch (item.rarity) {
        'legendary' || 'epic' => factor,
        'rare' => 0.5 + factor * 0.5,
        _ => 2.0 - factor,
      };
      final weight = item.weight <= 0
          ? 0
          : (item.weight * rarityBoost).round().clamp(1, 100000);
      return CaseDropItem(
        id: item.id,
        name: item.name,
        giftId: item.giftId,
        rewardType: item.rewardType,
        starsValue: item.starsValue,
        gramValue: item.gramValue,
        weight: weight,
        visualFrequency: item.visualFrequency,
        isTeaser: item.isTeaser,
        rarity: item.rarity,
        colorValue: item.colorValue,
      );
    }).toList();
    return copyWith(pool: nextPool);
  }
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