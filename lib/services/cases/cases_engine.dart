import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:terna/models/cases/cases_models.dart';

class CasesEngine {
  CasesEngine._();

  static const int winIndex = 75;
  static const int totalTiles = 100;

  static String _seed([int bytes = 32]) {
    final rng = Random.secure();
    return List<int>.generate(bytes, (_) => rng.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static CaseDropItem _pickWeighted(
    List<CaseDropItem> items,
    double roll, {
    required bool visual,
  }) {
    final total = items.fold<double>(0, (acc, it) {
      if (visual) {
        final freq = it.visualFrequency > 0
            ? it.visualFrequency
            : (it.weight > 0 ? it.weight : 3);
        return acc + max(1, freq);
      }
      return acc + (it.weight > 0 ? it.weight : 1);
    });
    var rand = roll * total;
    var picked = items.last;
    for (final item in items) {
      final w = visual
          ? max(
              1,
              item.visualFrequency > 0
                  ? item.visualFrequency
                  : (item.weight > 0 ? item.weight : 3),
            )
          : (item.weight > 0 ? item.weight : 1);
      if (rand < w) {
        picked = item;
        break;
      }
      rand -= w;
    }
    return picked;
  }

  static CaseOpenResult open({
    required CasePreset preset,
    String clientSeed = 'arena_player',
    int nonce = 1,
  }) {
    final winnable = preset.pool.where((it) => it.weight > 0).toList();
    if (winnable.isEmpty) {
      return CaseOpenResult.failure('No winnable items configured in this case');
    }

    final serverSeed = _seed();
    final payload = '$serverSeed:$clientSeed:$nonce:${preset.id}';
    final outcomeHash = sha256.convert(utf8.encode(payload)).toString();
    final rollFloat =
        int.parse(outcomeHash.substring(0, 8), radix: 16) / 0xFFFFFFFF;
    final wonItem = _pickWeighted(winnable, rollFloat, visual: false);

    final sorted = [...preset.pool]
      ..sort((a, b) => b.starsValue.compareTo(a.starsValue));
    final topTeaser = sorted.first;
    final teaserRng = Random(outcomeHash.hashCode);

    final reel = <CaseDropItem>[];
    for (var i = 0; i < totalTiles; i++) {
      if (i == winIndex) {
        reel.add(wonItem);
      } else if ((i == winIndex - 1 || i == winIndex + 1) &&
          teaserRng.nextDouble() < 0.55 &&
          topTeaser.id != wonItem.id) {
        reel.add(topTeaser);
      } else {
        final tileHash =
            sha256.convert(utf8.encode('$outcomeHash:tile:$i')).toString();
        final tileFloat =
            int.parse(tileHash.substring(0, 8), radix: 16) / 0xFFFFFFFF;
        reel.add(_pickWeighted(preset.pool, tileFloat, visual: true));
      }
    }

    return CaseOpenResult(
      success: true,
      wonItem: wonItem,
      winIndex: winIndex,
      reelStrip: reel,
    );
  }

  static List<CaseDropItem> previewReel(List<CaseDropItem> pool, {int count = 100}) {
    if (pool.isEmpty) return const [];
    return List<CaseDropItem>.generate(count, (i) => pool[i % pool.length]);
  }
}