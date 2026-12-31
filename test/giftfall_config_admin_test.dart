import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:terna/core/giftfall_config_admin_shortcuts.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';

GiftfallConfig loadConfig() {
  final raw = File('assets/giftfall/giftfall_symbols.json').readAsStringSync();
  return GiftfallConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

void main() {
  test('GiftfallConfig toJson/fromJson is stable', () {
    final original = loadConfig();
    final restored = GiftfallConfig.fromJson(original.toJson());
    expect(restored.cols, original.cols);
    expect(restored.rows, original.rows);
    expect(restored.symbols.length, original.symbols.length);
    expect(restored.refillClusterBoost, original.refillClusterBoost);
    expect(
      restored.volatilityWeightScale['medium']?['low'],
      original.volatilityWeightScale['medium']?['low'],
    );
    expect(restored.toJson()['minMatch'], original.minMatch);
  });

  test('withRtpTarget scales volatility weights with the RTP factor', () {
    final original = loadConfig();
    final higher = original.withRtpTarget(targetRtpPercent: 110);
    final lower = original.withRtpTarget(targetRtpPercent: 80);

    final base = original.volatilityWeightScale['medium']!['low']!;
    final hi = higher.volatilityWeightScale['medium']!['low']!;
    final lo = lower.volatilityWeightScale['medium']!['low']!;

    expect(hi, greaterThan(base));
    expect(lo, lessThan(base));
    expect(
      higher.bonusBoostScatterWeightMultiplier,
      greaterThan(original.bonusBoostScatterWeightMultiplier),
    );
  });

  test('GiftfallGrid.fromIdMatrix restores row-major cells', () {
    final grid = GiftfallGrid.fromIdMatrix(
      [
        ['a', 'b', 'c'],
        ['d', 'e', 'f'],
      ],
      cols: 3,
      rows: 2,
    );
    expect(grid.cells.length, 6);
    expect(grid.at(1, 0).symbolId, 'b');
    expect(grid.at(2, 1).symbolId, 'f');
  });
}
