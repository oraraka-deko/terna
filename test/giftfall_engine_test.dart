import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';
import 'package:terna/services/giftfall/giftfall_engine.dart';
import 'package:terna/services/giftfall/provably_fair_rng.dart';

GiftfallConfig loadConfig() {
  final raw = File('assets/giftfall/giftfall_symbols.json').readAsStringSync();
  return GiftfallConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

void main() {
  late GiftfallConfig config;
  late GiftfallEngine engine;

  setUp(() {
    config = loadConfig();
    engine = GiftfallEngine(config);
  });

  test('config freezes 11 unique gift symbols', () {
    expect(config.symbols.length, 11);
    expect(config.symbols.map((s) => s.giftId).toSet().length, 11);
    expect(config.cols, 6);
    expect(config.rows, 5);
  });

  test('same seeds produce the same round', () {
    GiftfallRoundResult play() {
      final rng = ProvablyFairRng(
        serverSeed: 'server-seed-aaa',
        clientSeed: 'client-seed-bbb',
        nonce: 7,
      );
      return engine.playRound(
        rng: rng,
        baseBet: 10,
        mode: GiftfallSpinMode.normal,
      );
    }

    final a = play();
    final b = play();
    expect(a.baseSpin.initialGrid.toIdMatrix(), b.baseSpin.initialGrid.toIdMatrix());
    expect(a.totalMultiplier, b.totalMultiplier);
    expect(a.winAmount, b.winAmount);
  });

  test('8 matching regular symbols form a paying cluster', () {
    final id = config.symbols.firstWhere((s) => s.kind == GiftfallSymbolKind.regular).id;
    final filler = config.symbols
        .firstWhere((s) => s.kind == GiftfallSymbolKind.regular && s.id != id)
        .id;
    final cells = List<GiftfallCell>.generate(30, (i) {
      return GiftfallCell(symbolId: i < 8 ? id : filler);
    });
    // Make filler counts unique and below 8 by mixing remaining regulars.
    final regulars = config.symbols
        .where((s) => s.kind == GiftfallSymbolKind.regular)
        .map((s) => s.id)
        .toList();
    for (var i = 8; i < 30; i++) {
      cells[i] = GiftfallCell(symbolId: regulars[1 + ((i - 8) % (regulars.length - 1))]);
    }
    // Ensure no other symbol reaches 8.
    final grid = GiftfallGrid(cols: 6, rows: 5, cells: cells);
    final wins = engine.evaluateRegularWins(grid);
    expect(wins.any((w) => w.symbolId == id && w.count >= 8), isTrue);
  });

  test('buy bonus forces at least 4 scatters on the opening grid', () {
    final rng = ProvablyFairRng(
      serverSeed: 'buy-bonus-seed',
      clientSeed: 'client',
      nonce: 1,
    );
    final result = engine.playRound(
      rng: rng,
      baseBet: 10,
      mode: GiftfallSpinMode.buyBonus,
    );
    expect(result.baseSpin.scatterCount, greaterThanOrEqualTo(4));
    expect(result.baseSpin.freeSpinsAwarded, greaterThanOrEqualTo(10));
    expect(result.freeSpins.length, greaterThanOrEqualTo(10));
  });

  test('base play hits often and frequently chains tumbles', () {
    const spins = 12000;
    var hits = 0;
    var multiStep = 0;
    var microWins = 0;
    var dead = 0;
    var bonuses = 0;
    var payoutSum = 0.0;
    var basePayoutSum = 0.0;

    for (var i = 0; i < spins; i++) {
      final rng = ProvablyFairRng(
        serverSeed: 'giftfall-sim-seed',
        clientSeed: 'giftfall-sim-client',
        nonce: i + 1,
      );
      final result = engine.playRound(
        rng: rng,
        baseBet: 1,
        mode: GiftfallSpinMode.normal,
      );
      final mult = result.baseSpin.totalMultiplier;
      payoutSum += result.totalMultiplier;
      basePayoutSum += result.baseSpin.totalMultiplier;
      if (result.freeSpins.isNotEmpty) bonuses++;
      if (mult > 0) {
        hits++;
      } else {
        dead++;
      }
      if (result.baseSpin.tumbleSteps.length >= 2) {
        multiStep++;
      }
      if (mult >= 0.3 && mult <= 0.9) {
        microWins++;
      }
    }

    final hitRate = hits / spins;
    final multiRate = multiStep / spins;
    final rtp = payoutSum / spins;
    // ignore: avoid_print
    print(
      'hitRate=$hitRate multiRate=$multiRate microWins=${microWins / spins} dead=${dead / spins} bonus=${bonuses / spins} baseRtp=${basePayoutSum / spins} rtp=$rtp',
    );

    expect(hitRate, inInclusiveRange(0.45, 0.55));
    expect(multiRate, greaterThan(0.12));
    expect(microWins / spins, greaterThan(0.08));
    expect(rtp, inInclusiveRange(0.88, 1.04));
  });

  test('estimateRtp returns finite Monte Carlo stats', () {
    final stats = GiftfallEngine.estimateRtp(
      config: config,
      sampleCount: 40,
      seedPrefix: 'giftfall-rtp-smoke',
    );
    expect(stats['sampleCount'], 40);
    expect(stats['actualRtpPercent'], inInclusiveRange(0, 400));
    expect(stats['winRatePercent'], inInclusiveRange(0, 100));
    expect(stats['avgMultiplier'], greaterThanOrEqualTo(0));
  });

  test('HMAC rng is deterministic for the same cursor chain', () {
    final a = ProvablyFairRng(serverSeed: 's', clientSeed: 'c', nonce: 3);
    final b = ProvablyFairRng(serverSeed: 's', clientSeed: 'c', nonce: 3);
    final seqA = List.generate(20, (_) => a.nextFloat());
    final seqB = List.generate(20, (_) => b.nextFloat());
    expect(seqA, seqB);
  });
}
