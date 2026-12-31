import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:terna/core/daily_big_win_policy.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/game_ui_config.dart';
import 'package:terna/features/giftfall/giftfall_replay_runner.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/services/core/daily_big_wins_store.dart';
import 'package:terna/services/giftfall/giftfall_audio_service.dart';
import 'package:terna/services/giftfall/giftfall_config_loader.dart';
import 'package:terna/services/giftfall/giftfall_engine.dart';
import 'package:terna/services/giftfall/provably_fair_rng.dart';

class GiftfallViewModel extends ChangeNotifier {
  UserInventory inventory;
  final UserInventory Function() readInventory;
  final Future<void> Function({int starsDelta, double gramDelta})
      applyBalanceDelta;

  GiftfallConfig? config;
  GiftfallEngine? engine;
  GameUiConfig uiConfig = const GameUiConfig();
  bool isLoading = true;
  String? loadError;

  Currency currency = Currency.stars;
  int starsBetIndex = 3; // 10 stars
  int gramBetIndex = 1; // 0.2 gram
  bool bonusBoost = false;
  GiftfallVolatility volatility = GiftfallVolatility.medium;
  GiftfallSpeed speed = GiftfallSpeed.normal;

  late String serverSeed;
  late String serverSeedHash;
  String clientSeed = 'terna-giftfall';
  int nonce = 0;
  String? revealedServerSeed;

  GiftfallGrid? displayGrid;
  GiftfallGrid? previousGrid;
  Set<int> highlighted = {};
  Set<int> exploding = {};
  Set<int> removedForCollapse = {};
  List<GiftfallWinPopup> popups = [];
  GiftfallAnimCue cue = GiftfallAnimCue.idle;
  int animToken = 0;
  Duration animDuration = const Duration(milliseconds: 1);
  bool scatterPulse = false;
  bool multiplierFly = false;
  int scatterCount = 0;

  bool isBusy = false;
  bool skipRequested = false;

  bool inFreeSpins = false;
  int freeSpinsRemaining = 0;
  int freeSpinsTotal = 0;
  int freeSpinCurrent = 0;
  double bonusHouseWin = 0;
  int activeMultiplierSum = 0;
  String? bannerText;

  double lastWin = 0;
  double displayedWin = 0;
  String statusText = 'Place a bet and spin';

  bool autoSpin = false;
  int autoSpinsLeft = 0;
  bool autoStopOnBonus = true;

  final GiftfallSessionStats session = GiftfallSessionStats();
  final List<GiftfallRoundProof> history = [];
  final List<GameReplayRecord> legendaryReplays = [];
  final DailyBigWinsStore _bigWinsStore = DailyBigWinsStore();

  bool isReplaying = false;
  String? activeReplayLabel;
  GiftfallReplayRunner? _replayRunner;

  GiftfallViewModel({
    required this.inventory,
    required this.readInventory,
    required this.applyBalanceDelta,
  }) {
    _rotateSeeds(revealPrevious: false);
    _load();
  }

  void syncInventory(UserInventory next) {
    inventory = next;
  }

  double get baseBet {
    final cfg = config;
    if (cfg == null) return currency == Currency.stars ? 10 : 0.2;
    if (currency == Currency.stars) {
      return cfg.betOptionsStars[
              starsBetIndex.clamp(0, cfg.betOptionsStars.length - 1)]
          .toDouble();
    }
    return cfg.betOptionsGram[
        gramBetIndex.clamp(0, cfg.betOptionsGram.length - 1)];
  }

  double get chargedBet {
    final cfg = config;
    if (cfg == null) return baseBet;
    if (bonusBoost) {
      return double.parse(
          (baseBet * cfg.bonusBoostCostMultiplier).toStringAsFixed(4));
    }
    return baseBet;
  }

  double get buyBonusCost {
    final cfg = config;
    if (cfg == null) return baseBet * 100;
    return double.parse(
        (baseBet * cfg.buyBonusCostMultiplier).toStringAsFixed(4));
  }

  double get balance {
    final current = readInventory();
    return currency == Currency.stars
        ? current.starsBalance.toDouble()
        : current.gramBalance;
  }

  bool get isTurbo => speed == GiftfallSpeed.turbo;

  Duration scaled(int ms) {
    final scaledMs = (ms * speed.durationScale).round().clamp(40, 4000);
    return Duration(milliseconds: scaledMs);
  }

  Future<void> _load() async {
    try {
      final loaded = await GiftfallConfigLoader.loadBundle();
      config = loaded.config;
      uiConfig = loaded.uiConfig;
      engine = GiftfallEngine(config!);
      displayGrid = engine!
          .playRound(
            rng: ProvablyFairRng(
              serverSeed: 'giftfall-preview',
              clientSeed: 'preview',
              nonce: 0,
            ),
            baseBet: 1,
            mode: GiftfallSpinMode.normal,
          )
          .baseSpin
          .initialGrid;
      scatterCount = _countScatters(displayGrid!);
      isLoading = false;
    } catch (e) {
      loadError = e.toString();
      isLoading = false;
    }
    notifyListeners();
  }

  void setCurrency(Currency value) {
    if (isBusy) return;
    currency = value;
    GiftfallAudioService.click();
    notifyListeners();
  }

  void cycleSpeed() {
    speed = speed.next;
    GiftfallAudioService.click();
    notifyListeners();
  }

  void setTurbo(bool enabled) {
    if (isBusy) return;
    speed = enabled ? GiftfallSpeed.turbo : GiftfallSpeed.normal;
    GiftfallAudioService.click();
    notifyListeners();
  }

  void toggleSound() {
    GiftfallAudioService.toggleSound();
    notifyListeners();
  }

  void changeBet(int delta) {
    if (isBusy || config == null) return;
    if (currency == Currency.stars) {
      starsBetIndex =
          (starsBetIndex + delta).clamp(0, config!.betOptionsStars.length - 1);
    } else {
      gramBetIndex =
          (gramBetIndex + delta).clamp(0, config!.betOptionsGram.length - 1);
    }
    GiftfallAudioService.click();
    notifyListeners();
  }

  void toggleBonusBoost() {
    if (isBusy) return;
    bonusBoost = !bonusBoost;
    GiftfallAudioService.click();
    notifyListeners();
  }

  void setClientSeed(String value) {
    if (isBusy) return;
    clientSeed = value.trim().isEmpty ? 'terna-giftfall' : value.trim();
    notifyListeners();
  }

  void setVolatility(GiftfallVolatility value) {
    if (isBusy) return;
    volatility = value;
    notifyListeners();
  }

  void rotateServerSeed() {
    if (isBusy) return;
    _rotateSeeds(revealPrevious: true);
    notifyListeners();
  }

  void onPrimarySpinTap() {
    if (isReplaying) return;
    if (isBusy) {
      skipRequested = true;
      GiftfallAudioService.click();
      notifyListeners();
      return;
    }
    unawaited(spin());
  }

  void _rotateSeeds({required bool revealPrevious}) {
    if (revealPrevious) {
      revealedServerSeed = serverSeed;
    }
    serverSeed = ProvablyFairRng.randomSeed();
    serverSeedHash = ProvablyFairRng(
      serverSeed: serverSeed,
      clientSeed: clientSeed,
      nonce: 0,
    ).serverSeedHash;
    nonce = 0;
  }

  Future<void> spin({bool buyBonus = false}) async {
    if (isBusy || isReplaying || engine == null || config == null) return;

    final charge = buyBonus ? buyBonusCost : chargedBet;
    if (balance < charge) {
      statusText = 'Insufficient balance';
      notifyListeners();
      return;
    }

    isBusy = true;
    skipRequested = false;
    lastWin = 0;
    displayedWin = 0;
    bonusHouseWin = 0;
    activeMultiplierSum = 0;
    bannerText = null;
    inFreeSpins = false;
    freeSpinsRemaining = 0;
    freeSpinsTotal = 0;
    freeSpinCurrent = 0;
    highlighted = {};
    exploding = {};
    popups = [];
    scatterPulse = false;
    multiplierFly = false;
    statusText = buyBonus ? 'Buying bonus...' : 'Spinning...';
    notifyListeners();

    await _debit(charge);

    nonce++;
    final rng = ProvablyFairRng(
      serverSeed: serverSeed,
      clientSeed: clientSeed,
      nonce: nonce,
    );

    final mode = buyBonus
        ? GiftfallSpinMode.buyBonus
        : (bonusBoost ? GiftfallSpinMode.bonusBoost : GiftfallSpinMode.normal);

    final rtpBefore = session.actualRtp;
    final result = engine!.playRound(
      rng: rng,
      baseBet: baseBet,
      mode: mode,
      volatility: volatility,
    );

    await _animateSpin(result.baseSpin, freeSpin: false);

    var totalWin = result.baseSpin.totalMultiplier * baseBet;
    displayedWin = totalWin;
    notifyListeners();

    if (result.freeSpins.isNotEmpty) {
      inFreeSpins = true;
      freeSpinsTotal = result.baseSpin.freeSpinsAwarded;
      freeSpinsRemaining = result.baseSpin.freeSpinsAwarded;
      freeSpinCurrent = 0;
      bonusHouseWin = 0;
      bannerText = 'BONUS HOUSE  +$freeSpinsTotal SPINS';
      statusText = 'Free Spins Unlocked';
      GiftfallAudioService.bonusTrigger();
      notifyListeners();
      await _wait(750);
      bannerText = null;

      for (final fs in result.freeSpins) {
        freeSpinCurrent++;
        freeSpinsRemaining = (freeSpinsRemaining - 1).clamp(0, 999);
        statusText = 'Free Spin $freeSpinCurrent / $freeSpinsTotal';
        notifyListeners();

        await _animateSpin(fs, freeSpin: true);

        final spinWin = fs.totalMultiplier * baseBet;
        bonusHouseWin += spinWin;
        totalWin += spinWin;
        displayedWin = totalWin;
        if (fs.multiplierSum > 0) {
          activeMultiplierSum = fs.multiplierSum;
        }

        if (fs.freeSpinsRetriggered > 0) {
          freeSpinsTotal += fs.freeSpinsRetriggered;
          freeSpinsRemaining += fs.freeSpinsRetriggered;
          bannerText = '+${fs.freeSpinsRetriggered} FREE SPINS!';
          GiftfallAudioService.bonusTrigger();
          notifyListeners();
          await _wait(650);
          bannerText = null;
        }
      }

      inFreeSpins = false;
      freeSpinsRemaining = 0;
    }

    lastWin = double.parse(totalWin.toStringAsFixed(4));
    displayedWin = lastWin;
    if (lastWin > 0) {
      await _credit(lastWin);
      statusText = 'Win ${_formatAmount(lastWin)}';
      if (lastWin >= baseBet * 10) {
        bannerText = 'BIG WIN!  +${_formatAmount(lastWin)}';
        GiftfallAudioService.bigWin();
      }
    } else {
      statusText = 'No win';
    }

    session.totalSpins++;
    session.totalWagered += charge;
    session.totalWon += lastWin;

    final proof = _buildProof(
      mode: mode,
      charge: charge,
      result: result,
      rtpBefore: rtpBefore,
    );
    history.insert(0, proof);
    if (history.length > 80) history.removeLast();

    final replay = buildGiftfallReplay(proof: proof, result: result);
    if (replay.multiplier >= DailyBigWinPolicy.minMultiplierToSave) {
      legendaryReplays.insert(0, replay);
      if (legendaryReplays.length > DailyBigWinPolicy.maxRecordsPerDay) {
        legendaryReplays.removeLast();
      }
      unawaited(_bigWinsStore.addRecord(replay));
    }

    cue = GiftfallAnimCue.idle;
    highlighted = {};
    exploding = {};
    popups = [];
    scatterPulse = scatterCount >= 3;
    skipRequested = false;
    isBusy = false;
    notifyListeners();

    if (autoSpin && autoSpinsLeft > 0) {
      autoSpinsLeft--;
      final hitBonus = result.freeSpins.isNotEmpty;
      if (autoSpinsLeft <= 0 ||
          (autoStopOnBonus && hitBonus) ||
          balance < chargedBet) {
        autoSpin = false;
        autoSpinsLeft = 0;
        notifyListeners();
        return;
      }
      await Future<void>.delayed(scaled(450));
      unawaited(spin());
    }
  }

  Future<void> startAuto(int count) async {
    if (isBusy || isReplaying) return;
    autoSpin = true;
    autoSpinsLeft = count;
    GiftfallAudioService.click();
    notifyListeners();
    await spin();
  }

  void stopAuto() {
    autoSpin = false;
    autoSpinsLeft = 0;
    GiftfallAudioService.click();
    notifyListeners();
  }

  Future<void> _wait(int ms) async {
    final d = skipRequested ? const Duration(milliseconds: 50) : scaled(ms);
    await Future<void>.delayed(d);
  }

  Future<void> _playCue(GiftfallAnimCue next, int ms) async {
    cue = next;
    animDuration =
        skipRequested ? const Duration(milliseconds: 60) : scaled(ms);
    animToken++;
    notifyListeners();
    await Future<void>.delayed(animDuration);
  }

  Future<void> _animateSpin(
    GiftfallSpinResult spin, {
    required bool freeSpin,
  }) async {
    previousGrid = displayGrid;
    highlighted = {};
    exploding = {};
    popups = [];
    scatterPulse = false;
    multiplierFly = false;

    GiftfallAudioService.spinStart();
    await _playCue(GiftfallAnimCue.dropOut, 380);

    displayGrid = spin.initialGrid;
    scatterCount = spin.scatterCount;
    previousGrid = null;
    await _playCue(GiftfallAnimCue.dropIn, 640);
    GiftfallAudioService.tileLand(2);

    if (scatterCount >= 1) {
      scatterPulse = scatterCount >= 3;
      if (scatterCount >= 3) {
        GiftfallAudioService.scatterHit(scatterCount);
      }
      await _playCue(
          GiftfallAnimCue.scatterPulse, scatterCount >= 3 ? 400 : 220);
      scatterPulse = scatterCount >= 3;
    }

    var runningWin = inFreeSpins ? bonusHouseWin : 0.0;
    for (var i = 0; i < spin.tumbleSteps.length; i++) {
      final step = spin.tumbleSteps[i];
      displayGrid = step.gridBefore;
      highlighted = step.removedPositions.toSet();
      exploding = {};
      popups = _popupsFor(step);
      await _playCue(GiftfallAnimCue.highlight, 320);

      exploding = step.removedPositions.toSet();
      GiftfallAudioService.tumblePop(i);
      await _playCue(GiftfallAnimCue.explode, 240);

      runningWin += step.stepPayoutMultiplier * baseBet;
      displayedWin = runningWin;
      previousGrid = step.gridBefore;
      displayGrid = step.gridAfter;
      removedForCollapse = step.removedPositions.toSet();
      highlighted = {};
      exploding = {};
      scatterCount = _countScatters(step.gridAfter);
      await _playCue(GiftfallAnimCue.collapse, 500);
      popups = [];
      await _wait(160);
    }

    displayGrid = spin.finalGrid;
    scatterCount = spin.scatterCount;
    if (freeSpin && spin.multiplierSum > 0 && spin.tumblePayMultiplier > 0) {
      activeMultiplierSum = spin.multiplierSum;
      multiplierFly = true;
      GiftfallAudioService.multiplierCharge(spin.multiplierSum);
      await _playCue(GiftfallAnimCue.multiplierFly, 520);
      multiplierFly = false;
    }

    cue = GiftfallAnimCue.idle;
    notifyListeners();
  }

  List<GiftfallWinPopup> _popupsFor(GiftfallTumbleStep step) {
    final cfg = config!;
    return step.clusters.map((cluster) {
      var colSum = 0.0;
      var rowSum = 0.0;
      for (final index in cluster.positions) {
        colSum += index % cfg.cols;
        rowSum += index ~/ cfg.cols;
      }
      final n = cluster.positions.length;
      final amount = cluster.multiplier * baseBet;
      final def = cfg.symbolById(cluster.symbolId);
      final color = switch (def.tier) {
        'low' => ColorHint.cyan,
        'mid' => ColorHint.lime,
        'high' => ColorHint.gold,
        _ => ColorHint.pink,
      };
      return GiftfallWinPopup(
        text: '+${_formatAmount(amount)}',
        xFrac: ((colSum / n) + 0.5) / cfg.cols,
        yFrac: ((rowSum / n) + 0.5) / cfg.rows,
        color: color,
      );
    }).toList();
  }

  int _countScatters(GiftfallGrid grid) {
    final cfg = config;
    if (cfg == null) return 0;
    var count = 0;
    for (final cell in grid.cells) {
      if (cfg.symbolById(cell.symbolId).kind == GiftfallSymbolKind.scatter) {
        count++;
      }
    }
    return count;
  }

  Future<void> _debit(double amount) async {
    if (currency == Currency.stars) {
      await applyBalanceDelta(starsDelta: -amount.round(), gramDelta: 0);
    } else {
      await applyBalanceDelta(starsDelta: 0, gramDelta: -amount);
    }
    inventory = readInventory();
  }

  Future<void> _credit(double amount) async {
    if (currency == Currency.stars) {
      await applyBalanceDelta(starsDelta: amount.round(), gramDelta: 0);
    } else {
      await applyBalanceDelta(starsDelta: 0, gramDelta: amount);
    }
    inventory = readInventory();
  }

  GiftfallRoundProof _buildProof({
    required GiftfallSpinMode mode,
    required double charge,
    required GiftfallRoundResult result,
    required double rtpBefore,
  }) {
    final canonical = <String, dynamic>{
      'nonce': nonce,
      'serverSeedHash': serverSeedHash,
      'clientSeed': clientSeed,
      'mode': mode.name,
      'baseBet': baseBet,
      'chargedAmount': charge,
      'winAmount': lastWin,
      'totalMultiplier': result.totalMultiplier,
      'initialGrid': result.baseSpin.initialGrid.toIdMatrix(),
      'tumbleSteps': result.baseSpin.tumbleSteps.map((s) => s.toJson()).toList(),
      'freeSpins': result.freeSpins.map((s) => s.toJson()).toList(),
    };
    final proofHash = GiftfallEngine.hashProof(canonical);
    return GiftfallRoundProof(
      roundId: 'giftfall-$nonce-${DateTime.now().millisecondsSinceEpoch}',
      timestampIso: DateTime.now().toUtc().toIso8601String(),
      nonce: nonce,
      serverSeedHash: serverSeedHash,
      clientSeed: clientSeed,
      revealedServerSeed: revealedServerSeed,
      mode: mode.name,
      baseBet: baseBet,
      chargedAmount: charge,
      winAmount: lastWin,
      totalMultiplier: result.totalMultiplier,
      currency: currency.name,
      sessionStats: {
        ...session.toJson(),
        'actualRtpBefore': rtpBefore,
        'volatility': volatility.name,
      },
      initialGrid: result.baseSpin.initialGrid.toIdMatrix(),
      tumbleSteps: result.baseSpin.tumbleSteps.map((s) => s.toJson()).toList(),
      freeSpins: result.freeSpins.map((s) => s.toJson()).toList(),
      proofHash: proofHash,
    );
  }

  String exportProofJson({GiftfallRoundProof? single}) {
    if (single != null) {
      return const JsonEncoder.withIndent('  ').convert(single.toJson());
    }
    return const JsonEncoder.withIndent('  ').convert({
      'serverSeedHash': serverSeedHash,
      'clientSeed': clientSeed,
      'revealedServerSeed': revealedServerSeed,
      'session': session.toJson(),
      'rounds': history.map((h) => h.toJson()).toList(),
    });
  }

  String _formatAmount(double value) {
    if (currency == Currency.stars) return '${value.round()} ⭐';
    return '${value.toStringAsFixed(2)} GRAM';
  }

  GameReplayRecord buildGiftfallReplay({
    required GiftfallRoundProof proof,
    required GiftfallRoundResult result,
  }) {
    final steps = <ReplayStepEvent>[
      ReplayStepEvent(
        type: 'initial_grid',
        delayMs: 420,
        payload: {
          'grid': result.baseSpin.initialGrid.toIdMatrix(),
          'cells': result.baseSpin.initialGrid.toCellMaps(),
        },
      ),
    ];

    for (final step in result.baseSpin.tumbleSteps) {
      steps.add(ReplayStepEvent(
        type: 'tumble',
        delayMs: 520,
        payload: step.toReplayJson(),
      ));
    }

    for (var i = 0; i < result.freeSpins.length; i++) {
      final fs = result.freeSpins[i];
      steps.add(ReplayStepEvent(
        type: 'free_spin',
        delayMs: 650,
        payload: {
          'index': i + 1,
          'total': result.freeSpins.length,
          'spin': fs.toReplayJson(),
        },
      ));
    }

    return GameReplayRecord(
      gameId: 'giftfall',
      roundId: proof.roundId,
      serverSeedHash: proof.serverSeedHash,
      clientSeed: proof.clientSeed,
      nonce: proof.nonce,
      bet: proof.chargedAmount,
      winAmount: proof.winAmount,
      multiplier: proof.totalMultiplier,
      proofHash: proof.proofHash,
      steps: steps,
    );
  }

  Future<void> playReplay(GameReplayRecord record) async {
    if (isBusy || isReplaying || config == null) return;
    isReplaying = true;
    isBusy = true;
    activeReplayLabel =
        '${uiConfig.replayButtonLabel} x${record.multiplier.toStringAsFixed(1)}';
    statusText = 'Replaying #${record.nonce}...';
    notifyListeners();

    final runner = GiftfallReplayRunner(
      config: config!,
      baseBet: record.bet <= 0 ? baseBet : record.bet,
    );
    _replayRunner = runner;
    void sync() => _copyReplaySurface(runner.surface);
    runner.surface.addListener(sync);
    try {
      await runner.play(record);
    } finally {
      runner.surface.removeListener(sync);
      runner.dispose();
      _replayRunner = null;
      highlighted = {};
      exploding = {};
      bannerText = null;
      inFreeSpins = false;
      isReplaying = false;
      isBusy = false;
      activeReplayLabel = null;
      statusText = 'Replay finished';
      notifyListeners();
    }
  }

  void stopReplay() {
    _replayRunner?.stop();
  }

  void _copyReplaySurface(GiftfallReplaySurface surface) {
    displayGrid = surface.displayGrid ?? displayGrid;
    previousGrid = surface.previousGrid;
    highlighted = surface.highlighted;
    exploding = surface.exploding;
    removedForCollapse = surface.removedForCollapse;
    popups = surface.popups;
    cue = surface.cue;
    animToken = surface.animToken;
    animDuration = surface.animDuration;
    scatterPulse = surface.scatterPulse;
    multiplierFly = surface.multiplierFly;
    scatterCount = surface.scatterCount;
    inFreeSpins = surface.inFreeSpins;
    freeSpinsRemaining = surface.freeSpinsRemaining;
    freeSpinsTotal = surface.freeSpinsTotal;
    freeSpinCurrent = surface.freeSpinCurrent;
    activeMultiplierSum = surface.activeMultiplierSum;
    bannerText = surface.bannerText;
    if (surface.statusText.isNotEmpty) statusText = surface.statusText;
    displayedWin = surface.displayedWin;
    notifyListeners();
  }

  @override
  void dispose() {
    stopReplay();
    super.dispose();
  }
}