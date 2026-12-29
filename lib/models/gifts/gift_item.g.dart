// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gift_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GiftItem _$GiftItemFromJson(Map<String, dynamic> json) => _GiftItem(
  giftId: json['giftId'] as String,
  name: json['name'] as String,
  priceStars: (json['priceStars'] as num).toInt(),
  priceGram: (json['priceGram'] as num).toDouble(),
  totalStock: (json['totalStock'] as num?)?.toInt() ?? 0,
  isUpgradeable: json['isUpgradeable'] as bool? ?? false,
  editionNumber: json['editionNumber'] as String,
  hasCloverBadge: json['hasCloverBadge'] as bool? ?? true,
  hasPickaxeBadge: json['hasPickaxeBadge'] as bool? ?? true,
  modelCount: (json['modelCount'] as num?)?.toInt() ?? 1,
  backdropCount: (json['backdropCount'] as num?)?.toInt() ?? 1,
  symbolCount: (json['symbolCount'] as num?)?.toInt() ?? 1,
  backgroundGradient: json['backgroundGradient'] == null
      ? const [Color(0xFF2E384D), Color(0xFF1E2330)]
      : const ColorListConverter().fromJson(json['backgroundGradient'] as List),
  sampleModelNames:
      (json['sampleModelNames'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  releaseTag: json['releaseTag'] as String?,
  isPlaceholder: json['isPlaceholder'] as bool? ?? false,
);

Map<String, dynamic> _$GiftItemToJson(_GiftItem instance) => <String, dynamic>{
  'giftId': instance.giftId,
  'name': instance.name,
  'priceStars': instance.priceStars,
  'priceGram': instance.priceGram,
  'totalStock': instance.totalStock,
  'isUpgradeable': instance.isUpgradeable,
  'editionNumber': instance.editionNumber,
  'hasCloverBadge': instance.hasCloverBadge,
  'hasPickaxeBadge': instance.hasPickaxeBadge,
  'modelCount': instance.modelCount,
  'backdropCount': instance.backdropCount,
  'symbolCount': instance.symbolCount,
  'backgroundGradient': const ColorListConverter().toJson(
    instance.backgroundGradient,
  ),
  'sampleModelNames': instance.sampleModelNames,
  'releaseTag': instance.releaseTag,
  'isPlaceholder': instance.isPlaceholder,
};
