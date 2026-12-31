import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';
import 'package:terna/services/giftfall/provably_fair_rng.dart';

class GiftfallEngine {
  final GiftfallConfig config;

  GiftfallEngine(this.config);

  GiftfallRoundResult playRound({
    required ProvablyFairRng rng,
    required double baseBet,
    required GiftfallSpinMode mode,
    GiftfallVolatility volatility = GiftfallVolatility.medium,
  }) {
    final boostScatter = mode == GiftfallSpinMode.bonusBoost;
    final forceScatters = mode == GiftfallSpinMode.buyBonus;

    final baseSpin = _playSpin(
      rng: rng,
      mode: forceScatters ? GiftfallSpinMode.buyBonus : mode,
      volatility: volatility,
      freeSpin: false,
      boostScatter: boostScatter,
      forceScatterCount: forceScatters ? config.scatterTrigger : 0,
    );

    final freeSpins = <GiftfallSpinResult>[];
    var remaining = baseSpin.freeSpinsAwarded;
    var totalMultiplier = baseSpin.totalMultiplier;

    while (remaining > 0) {
      remaining--;
      final fs = _playSpin(
        rng: rng,
        mode: GiftfallSpinMode.freeSpin,
        volatility: volatility,
        freeSpin: true,
        boostScatter: false,
        forceScatterCount: 0,
      );
      freeSpins.add(fs);
      totalMultiplier += fs.totalMultiplier;
      remaining += fs.freeSpinsRetriggered;
    }

    return GiftfallRoundResult(
      baseSpin: baseSpin,
      freeSpins: freeSpins,
      totalMultiplier: double.parse(totalMultiplier.toStringAsFixed(4)),
      winAmount: double.parse((baseBet * totalMultiplier).toStringAsFixed(4)),
    );
  }

  GiftfallSpinResult _playSpin({
    required ProvablyFairRng rng,
    required GiftfallSpinMode mode,
    required GiftfallVolatility volatility,
    required bool freeSpin,
    required bool boostScatter,
    required int forceScatterCount,
  }) {
    var grid = _fillGrid(
      rng: rng,
      volatility: volatility,
      freeSpin: freeSpin,
      boostScatter: boostScatter,
    );

    if (forceScatterCount > 0) {
      grid = _forceScatters(grid, rng, forceScatterCount);
    }

    final initial = grid;
    final steps = <GiftfallTumbleStep>[];
    var tumblePay = 0.0;

    while (true) {
      final clusters = evaluateRegularWins(grid);
      if (clusters.isEmpty) break;

      final removed = <int>{};
      var stepPay = 0.0;
      for (final c in clusters) {
        removed.addAll(c.positions);
        stepPay += c.multiplier;
      }
      tumblePay += stepPay;

      final after = tumbleAndRefill(
        grid: grid,
        removed: removed,
        rng: rng,
        volatility: volatility,
        freeSpin: freeSpin,
        boostScatter: boostScatter,
      );

      steps.add(
        GiftfallTumbleStep(
          gridBefore: grid,
          clusters: clusters,
          removedPositions: removed.toList()..sort(),
          stepPayoutMultiplier: double.parse(stepPay.toStringAsFixed(4)),
          gridAfter: after,
        ),
      );
      grid = after;
    }

    final scatterCount = _countKind(grid, GiftfallSymbolKind.scatter);
    final scatterPay = scatterCount >= config.scatterTrigger
        ? config.scatter.pay.payoutForCount(scatterCount)
        : 0.0;

    var multiplierSum = 0;
    if (freeSpin) {
      for (final cell in grid.cells) {
        if (cell.symbolId == config.multiplier.id) {
          multiplierSum += cell.multiplierValue ?? 0;
        }
      }
    }

    var total = tumblePay + scatterPay;
    if (freeSpin && multiplierSum > 0 && tumblePay > 0) {
      total = tumblePay * multiplierSum + scatterPay;
    }

    var awarded = 0;
    var retriggered = 0;
    if (!freeSpin) {
      awarded = config.freeSpinsForScatters(scatterCount);
    } else if (scatterCount >= config.retriggerMinScatters) {
      retriggered = config.retriggerExtraSpins;
    }

    return GiftfallSpinResult(
      mode: mode,
      initialGrid: initial,
      tumbleSteps: steps,
      finalGrid: grid,
      scatterCount: scatterCount,
      scatterPayMultiplier: scatterPay,
      tumblePayMultiplier: double.parse(tumblePay.toStringAsFixed(4)),
      multiplierSum: multiplierSum,
      totalMultiplier: double.parse(total.toStringAsFixed(4)),
      freeSpinsAwarded: awarded,
      freeSpinsRetriggered: retriggered,
    );
  }

  List<GiftfallWinCluster> evaluateRegularWins(GiftfallGrid grid) {
    final positionsById = <String, List<int>>{};
    for (var i = 0; i < grid.cells.length; i++) {
      final id = grid.cells[i].symbolId;
      final def = config.symbolById(id);
      if (def.kind != GiftfallSymbolKind.regular) continue;
      positionsById.putIfAbsent(id, () => []).add(i);
    }

    final clusters = <GiftfallWinCluster>[];
    positionsById.forEach((id, positions) {
      if (positions.length < config.minMatch) return;
      final def = config.symbolById(id);
      final pay = def.pay.payoutForCount(positions.length);
      if (pay <= 0) return;
      clusters.add(
        GiftfallWinCluster(
          symbolId: id,
          count: positions.length,
          multiplier: pay,
          positions: positions,
        ),
      );
    });
    return clusters;
  }

  GiftfallGrid tumbleAndRefill({
    required GiftfallGrid grid,
    required Set<int> removed,
    required ProvablyFairRng rng,
    required GiftfallVolatility volatility,
    required bool freeSpin,
    required bool boostScatter,
  }) {
    final next = List<GiftfallCell?>.filled(grid.cells.length, null);

    for (var col = 0; col < grid.cols; col++) {
      final survivors = <GiftfallCell>[];
      for (var row = grid.rows - 1; row >= 0; row--) {
        final index = row * grid.cols + col;
        if (!removed.contains(index)) {
          survivors.add(grid.cells[index]);
        }
      }
      var writeRow = grid.rows - 1;
      for (final cell in survivors) {
        next[writeRow * grid.cols + col] = cell;
        writeRow--;
      }
      while (writeRow >= 0) {
        next[writeRow * grid.cols + col] = _drawCell(
          rng: rng,
          volatility: volatility,
          freeSpin: freeSpin,
          boostScatter: boostScatter,
          clusterBoostIds: _commonSurvivorIds(grid, removed),
        );
        writeRow--;
      }
    }

    return GiftfallGrid(
      cols: grid.cols,
      rows: grid.rows,
      cells: next.cast<GiftfallCell>(),
    );
  }

  GiftfallGrid _fillGrid({
    required ProvablyFairRng rng,
    required GiftfallVolatility volatility,
    required bool freeSpin,
    required bool boostScatter,
  }) {
    final cells = List<GiftfallCell>.generate(config.cellCount, (_) {
      return _drawCell(
        rng: rng,
        volatility: volatility,
        freeSpin: freeSpin,
        boostScatter: boostScatter,
      );
    });
    return GiftfallGrid(cols: config.cols, rows: config.rows, cells: cells);
  }

  GiftfallGrid _forceScatters(
    GiftfallGrid grid,
    ProvablyFairRng rng,
    int needed,
  ) {
    final cells = List<GiftfallCell>.from(grid.cells);
    var have = cells.where((c) => c.symbolId == config.scatter.id).length;
    if (have >= needed) return grid;

    final candidates = <int>[];
    for (var i = 0; i < cells.length; i++) {
      if (cells[i].symbolId != config.scatter.id) candidates.add(i);
    }

    while (have < needed && candidates.isNotEmpty) {
      final pick = rng.nextInt(candidates.length);
      final index = candidates.removeAt(pick);
      cells[index] = GiftfallCell(symbolId: config.scatter.id);
      have++;
    }

    return GiftfallGrid(cols: grid.cols, rows: grid.rows, cells: cells);
  }

  Set<String> _commonSurvivorIds(GiftfallGrid grid, Set<int> removed) {
    final counts = <String, int>{};
    for (var i = 0; i < grid.cells.length; i++) {
      if (removed.contains(i)) continue;
      final id = grid.cells[i].symbolId;
      if (config.symbolById(id).kind != GiftfallSymbolKind.regular) continue;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    if (counts.isEmpty) return {};
    final ranked = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ranked.take(2).map((e) => e.key).toSet();
  }

  GiftfallCell _drawCell({
    required ProvablyFairRng rng,
    required GiftfallVolatility volatility,
    required bool freeSpin,
    required bool boostScatter,
    Set<String> clusterBoostIds = const {},
  }) {
    final items = <GiftfallSymbolDef>[];
    final weights = <int>[];
    final scale = config.volatilityWeightScale[volatility.name] ?? {};

    for (final symbol in config.symbols) {
      var weight = freeSpin && symbol.kind == GiftfallSymbolKind.multiplier
          ? symbol.freeSpinWeight
          : symbol.weight;
      if (symbol.kind == GiftfallSymbolKind.multiplier && !freeSpin) {
        weight = 0;
      }
      if (symbol.kind == GiftfallSymbolKind.scatter && boostScatter) {
        weight = (weight * config.bonusBoostScatterWeightMultiplier).round();
      }
      final tierScale = scale[symbol.tier] ?? 1.0;
      weight = (weight * tierScale).round();
      if (clusterBoostIds.contains(symbol.id)) {
        weight = (weight * config.refillClusterBoost).round();
      }
      if (weight <= 0) continue;
      items.add(symbol);
      weights.add(weight);
    }

    final picked = rng.pickWeighted(items, weights);
    if (picked.kind == GiftfallSymbolKind.multiplier) {
      final values = config.multiplierValues;
      final value = rng.pickWeighted(
        values.map((v) => v.value).toList(),
        values.map((v) => v.weight).toList(),
      );
      return GiftfallCell(symbolId: picked.id, multiplierValue: value);
    }
    return GiftfallCell(symbolId: picked.id);
  }

  int _countKind(GiftfallGrid grid, GiftfallSymbolKind kind) {
    var count = 0;
    for (final cell in grid.cells) {
      if (config.symbolById(cell.symbolId).kind == kind) count++;
    }
    return count;
  }

  static String hashProof(Map<String, dynamic> canonical) {
    final encoded = jsonEncode(canonical);
    return sha256.convert(utf8.encode(encoded)).toString();
  }

  /// Monte Carlo RTP checker for the Admin Panel.
  /// Runs [sampleCount] rounds and reports actual Win %, Avg Multiplier, and RTP %.
  static Map<String, double> estimateRtp({
    required GiftfallConfig config,
    int sampleCount = 500,
    String seedPrefix = 'rtp_probe',
    GiftfallSpinMode mode = GiftfallSpinMode.normal,
    GiftfallVolatility volatility = GiftfallVolatility.medium,
    double baseBet = 1,
  }) {
    final engine = GiftfallEngine(config);
    var wins = 0;
    var totalPayout = 0.0;
    var totalMultiplier = 0.0;

    for (var i = 0; i < sampleCount; i++) {
      final rng = ProvablyFairRng(
        serverSeed: '${seedPrefix}_server_$i',
        clientSeed: '${seedPrefix}_client',
        nonce: i + 1,
      );
      final result = engine.playRound(
        rng: rng,
        baseBet: baseBet,
        mode: mode,
        volatility: volatility,
      );
      totalMultiplier += result.totalMultiplier;
      totalPayout += result.winAmount;
      if (result.totalMultiplier > 0) wins++;
    }

    double quantize(double value) =>
        double.parse(value.toStringAsFixed(4));

    final winRatePct = sampleCount == 0 ? 0.0 : (wins / sampleCount) * 100.0;
    final actualRtpPct =
        sampleCount == 0 ? 0.0 : (totalPayout / (sampleCount * baseBet)) * 100.0;
    final avgMultiplier =
        sampleCount == 0 ? 0.0 : totalMultiplier / sampleCount;

    return {
      'sampleCount': sampleCount.toDouble(),
      'winRatePercent': quantize(winRatePct),
      'actualRtpPercent': quantize(actualRtpPct),
      'avgMultiplier': quantize(avgMultiplier),
    };
  }
}
