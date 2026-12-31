import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/gift_shop/lucky_buy_models.dart';
import 'package:terna/models/gifts/gift_item.dart';
import 'package:terna/models/inventory/user_inventory.dart';

/// Local lucky-buy engine mirroring area_game `/api/gifts/lucky-buy` logic.
class LuckyBuyEngine {
  LuckyBuyEngine._();

  static const int winIndex = 75;
  static const int totalTiles = 100;
  static const double casesHouseEdgePercent = 5.0;

  static int clampChance(int raw) => raw.clamp(1, 95);

  static double computeSpinPrice({
    required GiftItem gift,
    required Currency currency,
    required int winChancePercent,
    double houseEdgePercent = casesHouseEdgePercent,
  }) {
    final clamped = clampChance(winChancePercent);
    final targetValue =
        currency == Currency.stars ? gift.priceStars.toDouble() : gift.priceGram;
    final rawCost =
        (clamped / 100) * targetValue * (1 + houseEdgePercent / 100);
    if (currency == Currency.gram) {
      return max(0.01, double.parse(rawCost.toStringAsFixed(4)));
    }
    return max(1, rawCost.round().toDouble());
  }

  /// Idle reel preview (center tile shows the product at index 5).
  static List<LuckyReelTile> buildPreviewStrip({
    required GiftItem gift,
    required int winChancePercent,
    Random? random,
  }) {
    const previewTiles = 100;
    const previewCenter = 5;
    final rng = random ?? Random();
    final clamped = clampChance(winChancePercent);
    final product = LuckyReelTile.product(gift);
    final tiles = <LuckyReelTile>[];

    for (var i = 0; i < previewTiles; i++) {
      if (i == previewCenter) {
        tiles.add(product);
      } else {
        tiles.add(rng.nextDouble() * 100 <= clamped ? product : LuckyReelTile.failure);
      }
    }
    return tiles;
  }

  static String _randomHexSeed([int bytes = 32]) {
    final rng = Random.secure();
    return List<int>.generate(bytes, (_) => rng.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static LuckyBuySpinResult spin({
    required UserInventory inventory,
    required LuckyBuySpinRequest request,
  }) {
    final gift = request.targetGift;
    final clamped = clampChance(request.winChancePercent);
    final spinCost = computeSpinPrice(
      gift: gift,
      currency: request.currency,
      winChancePercent: clamped,
    );

    if (!request.isDemo) {
      if (request.currency == Currency.stars) {
        if (inventory.starsBalance < spinCost.round()) {
          return LuckyBuySpinResult.failure('Insufficient Stars balance');
        }
      } else if (inventory.gramBalance < spinCost) {
        return LuckyBuySpinResult.failure('Insufficient GRAM balance');
      }
    }

    final serverSeed = _randomHexSeed();
    final payload =
        '$serverSeed:${request.clientSeed}:${request.nonce}:${gift.giftId}:$clamped';
    final outcomeHex = sha256.convert(utf8.encode(payload)).toString();
    final rollFloat = int.parse(outcomeHex.substring(0, 8), radix: 16) / 0xFFFFFFFF;
    final rollPercentile = double.parse((rollFloat * 100).toStringAsFixed(4));
    final won = rollPercentile <= clamped;

    final productTile = LuckyReelTile.product(gift);
    final emptyTile = LuckyReelTile.failure;

    final teaserRng = Random(outcomeHex.hashCode);
    final nearMissTeaserIndex = !won && teaserRng.nextDouble() < 0.55
        ? (teaserRng.nextDouble() < 0.5 ? winIndex - 1 : winIndex + 1)
        : -1;

    final reelStrip = <LuckyReelTile>[];
    for (var i = 0; i < totalTiles; i++) {
      if (i == winIndex) {
        reelStrip.add(won ? productTile : emptyTile);
      } else if (i == nearMissTeaserIndex) {
        reelStrip.add(productTile);
      } else {
        final tileHash =
            sha256.convert(utf8.encode('$outcomeHex:lr:$i')).toString();
        final tileRoll =
            (int.parse(tileHash.substring(0, 8), radix: 16) / 0xFFFFFFFF) * 100;
        reelStrip.add(tileRoll <= clamped ? productTile : emptyTile);
      }
    }

    UserInventory? updated;
    if (!request.isDemo) {
      if (request.currency == Currency.stars) {
        final starsCost = spinCost.round();
        var next = inventory.copyWith(
          starsBalance: max(0, inventory.starsBalance - starsCost),
        );
        if (won) {
          next = next.copyWith(
            ownedGifts: [...next.ownedGifts, gift],
          );
        }
        updated = next;
      } else {
        var next = inventory.copyWith(
          gramBalance: double.parse(
            max(0, inventory.gramBalance - spinCost).toStringAsFixed(4),
          ),
        );
        if (won) {
          next = next.copyWith(
            ownedGifts: [...next.ownedGifts, gift],
          );
        }
        updated = next;
      }
    }

    return LuckyBuySpinResult(
      success: true,
      won: won,
      rollPercentile: rollPercentile,
      winIndex: winIndex,
      reelStrip: reelStrip,
      spinCost: spinCost,
      clampedChance: clamped,
      updatedInventory: updated,
    );
  }
}