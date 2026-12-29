import 'dart:ui';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'gift_item.freezed.dart';
part 'gift_item.g.dart';
class ColorListConverter
    implements JsonConverter<List<Color>, List<dynamic>> {
  const ColorListConverter();

  @override
  List<Color> fromJson(List<dynamic> json) {
    return json.map((e) => Color((e as num).toInt())).toList();
  }

  @override
  List<dynamic> toJson(List<Color> colors) {
    return colors.map((color) => color.toARGB32()).toList();
  }
}
@freezed
abstract class GiftItem with _$GiftItem {
  const GiftItem._();

  const factory GiftItem({
    required String giftId,
    required String name,
    required int priceStars,
    required double priceGram,

    @Default(0) int totalStock,
    @Default(false) bool isUpgradeable,

    required String editionNumber,

    @Default(true) bool hasCloverBadge,
    @Default(true) bool hasPickaxeBadge,

    @Default(1) int modelCount,
    @Default(1) int backdropCount,
    @Default(1) int symbolCount,

    @ColorListConverter()
    @Default([Color(0xFF2E384D), Color(0xFF1E2330)])
    List<Color> backgroundGradient,

    @Default([]) List<String> sampleModelNames,

    String? releaseTag,

    @Default(false) bool isPlaceholder,
  }) = _GiftItem;

  factory GiftItem.fromJson(Map<String, dynamic> json) =>
      _$GiftItemFromJson(json);

  /// Parses one row from assets/telegram/gifts/telegram_gifts.json (snake_case keys).
  factory GiftItem.fromCatalogJson(Map<String, dynamic> json, {int index = 0}) {
    final giftId = json['gift_id']?.toString() ?? '';
    final name = json['name']?.toString() ?? 'Gift';
    final priceStars = (json['price_stars'] as num?)?.toInt() ?? 25;

    final priceGram = double.parse(
      ((priceStars * 0.08) + ((giftId.hashCode % 500) / 100.0)).toStringAsFixed(2),
    );

    final editionSeed = (giftId.hashCode.abs() % 900000) + 100000;
    final editionNumber = '#$editionSeed';

    final isUpgradeable = json['is_upgradeable'] == true || (index % 3 == 0);
    final gradient = _extractGradient(json, index);

    final models = <String>[];
    if (json['sample_models'] is List) {
      for (final m in json['sample_models']) {
        if (m is Map && m['name'] != null) {
          models.add(m['name'].toString());
        }
      }
    }

    return GiftItem(
      giftId: giftId,
      name: name,
      priceStars: priceStars,
      priceGram: priceGram,
      totalStock: (json['total_stock'] as num?)?.toInt() ?? 10000,
      isUpgradeable: isUpgradeable,
      editionNumber: editionNumber,
      hasCloverBadge: index % 2 == 0,
      hasPickaxeBadge: isUpgradeable,
      modelCount: (json['model_count'] as num?)?.toInt() ?? models.length,
      backdropCount: (json['backdrop_count'] as num?)?.toInt() ?? 3,
      symbolCount: (json['symbol_count'] as num?)?.toInt() ?? 2,
      backgroundGradient: gradient,
      sampleModelNames: models,
      releaseTag: index < 5 ? 'NEW' : null,
      isPlaceholder: false,
    );
  }

  String get tgsPath => 'assets/telegram/gifts/tgs/gift_$giftId.tgs';
  String get webpPath => 'assets/telegram/gifts/webp/gift_$giftId.webp';
  String get pngPath => 'assets/telegram/gifts/png/gift_$giftId.png';

  static List<Color> _extractGradient(Map<String, dynamic> json, int index) {
    if (json['sample_backdrops'] is List && (json['sample_backdrops'] as List).isNotEmpty) {
      final first = (json['sample_backdrops'] as List).first;
      if (first is Map) {
        final centerHex = first['center_color']?.toString() ?? '';
        final edgeHex = first['edge_color']?.toString() ?? '';
        if (centerHex.isNotEmpty && edgeHex.isNotEmpty) {
          try {
            final c1 = _parseColor(centerHex);
            final c2 = _parseColor(edgeHex);
            return [c1.withValues(alpha: 0.85), c2.withValues(alpha: 0.95)];
          } catch (_) {}
        }
      }
    }

    // Default colorful palettes matching the screenshot (mint, burgundy, brown, lilac, cyan, amber)
    const palettes = [
      [Color(0xFF388E67), Color(0xFF1E4D37)], // Easter Egg emerald mint
      [Color(0xFF5B2245), Color(0xFF2C1021)], // Input Key magenta/burgundy
      [Color(0xFF8B3A2B), Color(0xFF481C14)], // Vice cream warm amber/rust
      [Color(0xFF5A4494), Color(0xFF281E48)], // Liberty lilac/violet
      [Color(0xFF946A28), Color(0xFF4A3412)], // Golden cone warm ochre
      [Color(0xFF286594), Color(0xFF12344D)], // Ocean blue
      [Color(0xFF2E7D32), Color(0xFF1B5E20)], // Forest green
      [Color(0xFF6A1B9A), Color(0xFF4A148C)], // Deep purple
    ];
    return palettes[index % palettes.length];
  }

  static Color _parseColor(String hex) {
    String clean = hex.replaceAll('#', '');
    if (clean.length == 6) clean = 'FF$clean';
    return Color(int.parse(clean, radix: 16));
  }
}

/// Collection metadata for the Collection filter bottom sheet (Image 2)
class GiftCollection {
  final String id;
  final String name;
  final String iconGiftId;
  final String supplyFormatted; // e.g. "242.5K 🎁"
  final double floorPriceGram; // e.g. 10.9
  final String volume24h; // e.g. "182.7K"
  final bool isNew;
  final bool isPlaceholder;

  const GiftCollection({
    required this.id,
    required this.name,
    required this.iconGiftId,
    required this.supplyFormatted,
    required this.floorPriceGram,
    required this.volume24h,
    this.isNew = false,
    this.isPlaceholder = true, // PLACEHOLDER
  });
}
