import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:terna/models/gifts/gift_item.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import '../../models/upgrade_game/upgrade_game_models.dart';

class UpgradeGiftsRepository {
  // Exchange rates matching area_game

  ///TODO changing with live realtime rate updater
  double tonRateUsd = 0.7;
  double starsRateUsd = 0.0120;
  double houseEdge = 0.05;
  double minMultiplier = 1.03;

  List<GiftItem> _cachedCatalog = [];

  /// Load catalog gifts from assets/telegram/gifts/telegram_gifts.json
  Future<List<GiftItem>> loadCatalog() async {
    if (_cachedCatalog.isNotEmpty) return _cachedCatalog;

    try {
      final jsonStr = await rootBundle.loadString('assets/telegram/gifts/telegram_gifts.json');
      final dynamic decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        var index = 0;
        _cachedCatalog = decoded
            .map(
              (item) => GiftItem.fromCatalogJson(
                item as Map<String, dynamic>,
                index: index++,
              ),
            )
            .where((g) => g.giftId.isNotEmpty)
            .toList();
      }
    } catch (_) {
      // Fallback: provide fallback gifts matching known asset IDs
      _cachedCatalog = _fallbackGifts;
    }

    if (_cachedCatalog.isEmpty) {
      _cachedCatalog = _fallbackGifts;
    }

    return _cachedCatalog;
  }

// This should fully replaced with real user inventory 
  Future<UserInventory> loadInitialPlaceholderInventory() async {
    final catalog = await loadCatalog();

    // Map each catalog gift to a user inventory item marked as placeholder
    final placeholderGifts = catalog.map((gift) {
      return gift.copyWith(
        isPlaceholder: true, // FLAG PLACEHOLDER
      );
    }).toList();

    return UserInventory(
      gramBalance: 10.0, // PLACEHOLDER: 10 TON
      starsBalance: 100, // PLACEHOLDER: 100 Stars
      ownedGifts: placeholderGifts, 
    );
  }

  double starsToTon(int stars) {
    if (tonRateUsd <= 0) return 0.0;
    return double.parse((stars * (starsRateUsd / tonRateUsd)).toStringAsFixed(4));
  }

  int tonToStars(double ton) {
    if (starsRateUsd <= 0) return 0;
    return (ton * (tonRateUsd / starsRateUsd)).round();
  }

  static final List<GiftItem> _fallbackGifts = [
   
  ];
}

