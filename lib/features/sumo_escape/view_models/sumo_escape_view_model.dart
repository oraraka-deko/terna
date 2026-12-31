import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:terna/core/daily_big_win_recorder.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/game_ui_config.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/models/sumo_escape/sumo_escape_models.dart';
import 'package:terna/services/api/gateway_api_service.dart';
import 'package:terna/services/sumo_escape/sumo_config_store.dart';
import 'package:terna/services/sumo_escape/sumo_escape_engine.dart';
import 'package:terna/services/sumo_escape/sumo_escape_repository.dart';
import 'package:terna/services/sumo_escape/sumo_rate_service.dart';
import 'package:terna/services/territory_game/npc_engine_service.dart';
import 'package:terna/services/territory_game/territory_slicing_service.dart';

class SumoEscapeViewModel extends ChangeNotifier {
  final SumoEscapeRepository repository;
  final SumoConfigStore configStore;
  final SumoRateService rateService;
  final UserInventory Function() readInventory;
  final Future<void> Function({int starsDelta, double gramDelta})
      applyBalanceDelta;

  SumoAdminConfig config = const SumoAdminConfig();
  final GameUiConfig uiConfig = GameUiConfig.forGame('sumo_escape');
  SumoRatesSnapshot rates = SumoRatesSnapshot(
    starRate: 0.012,
    gramRate: 5,
    gramSource: 'fallback',
    fetchedAtIso: DateTime.now().toUtc().toIso8601String(),
  );

  SumoMode mode = SumoMode.stars;
  int starsBet = 10;
  double gramBet = 0.2;
  SumoPhase phase = SumoPhase.waiting;
  String statusText = 'Join the ring';
  int waitLeft = 45;
  int countdownLeft = 15;
  double phaseLeft = 0;
  double elapsed = 0;
  int tick = 0;
  int gateCycle = 0;

  final List<SumoEntry> entries = [];
  List<SumoBall> balls = [];
  SumoGateOpening? gate;
  final List<SumoEscapeEvent> escapeLog = [];
  final List<Map<String, dynamic>> gateSchedule = [];
  String? winnerId;
  SumoRoundProof? lastProof;
  final List<SumoRoundProof> history = [];

  String roundId = '';
  String serverSeed = '';
  String serverSeedHash = '';
  bool localJoined = false;
  bool ready = false;
  int potStars = 0;
  double potGram = 0;

  Timer? _lobbyTimer;
  Timer? _countdownTimer;
  Timer? _simTimer;
  DateTime? _waitStarted;
  DateTime? _countdownStarted;
  DateTime? _lastSimAt;
  SumoEscapeEngine? _engine;
  double _accum = 0;
  bool _busyPayout = false;
  final Set<int> _npcJoinMarks = {};

  SumoEscapeViewModel({
    required this.readInventory,
    required this.applyBalanceDelta,
    SumoEscapeRepository? repository,
    SumoConfigStore? configStore,
    SumoRateService? rateService,
  })  : repository = repository ?? LocalSumoEscapeRepository(),
        configStore = configStore ?? SumoConfigStore(),
        rateService = rateService ?? SumoRateService() {
    _boot();
  }

  UserInventory get inventory => readInventory();

  Future<void> _boot() async {
    try {
      config = await configStore.load();
    } catch (_) {}
    waitLeft = config.waitCancelSec;
    countdownLeft = config.countdownSec;
    try {
      await NpcEngineService.init();
    } catch (_) {}
    try {
      await _newRound();
    } catch (_) {
      _engine ??= SumoEscapeEngine(
        config: config,
        seed: 'sumo_local_boot',
      );
      _startLobbyTicker();
    }
    ready = true;
    notifyListeners();
    unawaited(_refreshRatesAndNpcs());
  }

  Future<void> _refreshRatesAndNpcs() async {
    try {
      rates = await rateService.load(config);
      await NpcEngineService.init();
      history
        ..clear()
        ..addAll(await repository.loadHistory());
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _newRound() async {
    _lobbyTimer?.cancel();
    _countdownTimer?.cancel();
    _simTimer?.cancel();
    final started = await repository.startRound();
    roundId = started.roundId;
    serverSeed = started.serverSeed;
    serverSeedHash = started.serverSeedHash;
    entries.clear();
    balls = [];
    gate = null;
    escapeLog.clear();
    gateSchedule.clear();
    winnerId = null;
    localJoined = false;
    potStars = 0;
    potGram = 0;
    phase = SumoPhase.waiting;
    statusText = 'Join the ring';
    waitLeft = config.waitCancelSec;
    countdownLeft = config.countdownSec;
    phaseLeft = 0;
    elapsed = 0;
    tick = 0;
    gateCycle = 0;
    _waitStarted = DateTime.now();
    _countdownStarted = null;
    _npcJoinMarks.clear();
    _engine = SumoEscapeEngine(config: config, seed: serverSeed);
    _startLobbyTicker();
    notifyListeners();
  }

  void setMode(SumoMode next) {
    if (phase != SumoPhase.waiting || localJoined) return;
    mode = next;
    notifyListeners();
  }

  void bumpStars(int delta) {
    starsBet = (starsBet + delta).clamp(1, 500);
    notifyListeners();
  }

  void bumpGram(double delta) {
    gramBet = double.parse((gramBet + delta).clamp(0.1, 20).toStringAsFixed(2));
    notifyListeners();
  }

  Future<void> saveConfig(SumoAdminConfig next) async {
    config = next;
    await configStore.save(next);
    rates = await rateService.load(next);
    notifyListeners();
  }

  Future<void> joinLocal() async {
    if (!ready || phase != SumoPhase.waiting || localJoined) return;
    final stars = mode == SumoMode.gram ? 0 : starsBet;
    final gram = mode == SumoMode.stars ? 0.0 : gramBet;
    if (mode == SumoMode.mixed && stars <= 0 && gram <= 0) return;
    final inv = readInventory();
    if (inv.starsBalance < stars || inv.gramBalance + 1e-9 < gram) {
      statusText = 'Insufficient balance';
      notifyListeners();
      return;
    }
    await applyBalanceDelta(starsDelta: -stars, gramDelta: -gram);
    localJoined = true;
    _addEntry(
      SumoEntry(
        playerId: 'local_user',
        name: GatewayApiService().currentUsername,
        colorValue: territoryColorForSeat(entries.length).toARGB32(),
        starsAmount: stars,
        gramAmount: gram,
        normalizedValue: sumoNormalizedValue(
          starsAmount: stars,
          gramAmount: gram,
          starRate: rates.starRate,
          gramRate: rates.gramRate,
        ),
        isLocal: true,
      ),
    );
    await NpcEngineService.init();
    _seatNpcOpponent();
    _maybeFillHouseKeeper();
    if (config.devNpcHarnessEnabled) {
      _fillNpcHarness();
    }
    _stagePreviewBalls();
    if (entries.length >= 2) {
      _beginCountdown();
    } else {
      statusText = 'Waiting for a second fighter...';
      notifyListeners();
    }
  }

  void _stagePreviewBalls() {
    final engine = _engine;
    if (engine == null || entries.isEmpty) return;
    balls = engine.spawnBalls(entries);
  }

  void _beginCountdown() {
    if (phase == SumoPhase.countdown ||
        phase == SumoPhase.alerting ||
        phase == SumoPhase.gateOpen ||
        phase == SumoPhase.finished) {
      return;
    }
    phase = SumoPhase.countdown;
    countdownLeft = config.countdownSec;
    _countdownStarted = DateTime.now();
    _npcJoinMarks.clear();
    statusText = 'Fight in $countdownLeft';
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      syncClock();
    });
    _stagePreviewBalls();
    notifyListeners();
  }

  /// Advances wait/countdown from wall-clock time so the lobby still ticks
  /// if a periodic timer stalls on web.
  void syncClock() {
    if (phase == SumoPhase.waiting) {
      if (entries.length >= 2) {
        _beginCountdown();
        return;
      }
      if (localJoined && _waitStarted != null) {
        final waited = DateTime.now().difference(_waitStarted!).inSeconds;
        final nextWait =
            (config.waitCancelSec - waited).clamp(0, config.waitCancelSec);
        if (nextWait != waitLeft) {
          waitLeft = nextWait;
          statusText = 'Waiting ${waitLeft}s for opponent';
          notifyListeners();
        }
        if (waitLeft <= 0) {
          unawaited(_cancelAndRefund());
        }
      }
      return;
    }
    if (phase != SumoPhase.countdown || _countdownStarted == null) return;
    final elapsedSec =
        DateTime.now().difference(_countdownStarted!).inMilliseconds / 1000.0;
    final nextLeft =
        (config.countdownSec - elapsedSec).ceil().clamp(0, config.countdownSec);
    _maybeSeatNpcDuringCountdown(nextLeft);
    if (nextLeft != countdownLeft) {
      countdownLeft = nextLeft;
      statusText = countdownLeft > 0 ? 'Fight in $countdownLeft' : 'Launch!';
      notifyListeners();
    }
    if (countdownLeft <= 0) {
      _beginFight();
    }
  }

  void _addEntry(SumoEntry entry) {
    entries.add(entry);
    potStars += entry.starsAmount;
    potGram = double.parse((potGram + entry.gramAmount).toStringAsFixed(4));
  }

  void _maybeFillHouseKeeper() {
    if (!config.houseKeeperEnabled) return;
    if (entries.any((e) => e.isHouseKeeper)) return;
    if (entries.length >= 2) return;
    final hkStars = mode == SumoMode.gram ? 0 : math.max(1, starsBet);
    final hkGram = mode == SumoMode.stars ? 0.0 : gramBet;
    _addEntry(
      SumoEntry(
        playerId: 'house_keeper',
        name: 'House Keeper',
        colorValue: 0xFF94A3B8,
        starsAmount: hkStars,
        gramAmount: hkGram,
        normalizedValue: sumoNormalizedValue(
          starsAmount: hkStars,
          gramAmount: hkGram,
          starRate: rates.starRate,
          gramRate: rates.gramRate,
        ),
        isHouseKeeper: true,
      ),
    );
  }

  int get _npcSeatCap =>
      config.devNpcHarnessEnabled ? config.npcHarnessCount : 6;

  void _seatNpcOpponent() {
    if (entries.any((e) => e.isNpc)) return;
    _spawnNpcFighter();
  }

  void _maybeSeatNpcDuringCountdown(int secondsLeft) {
    if (phase != SumoPhase.countdown) return;
    if (entries.length >= _npcSeatCap) return;
    const marks = {12, 8, 4};
    if (!marks.contains(secondsLeft) || _npcJoinMarks.contains(secondsLeft)) {
      return;
    }
    _npcJoinMarks.add(secondsLeft);
    if (_spawnNpcFighter()) {
      _stagePreviewBalls();
      notifyListeners();
    }
  }

  bool _spawnNpcFighter() {
    if (entries.length >= _npcSeatCap) return false;
    final occupied = entries.map((e) => e.playerId).toSet();
    final npc = NpcEngineService.pickRandomNpc(occupied);
    if (npc == null) return false;
    occupied.add(NpcEngineService.npcPlayerId(npc.userId));
    final npcStars = mode == SumoMode.gram
        ? 0
        : (5 + (entries.length * 7) % 36);
    final npcGram = mode == SumoMode.stars
        ? 0.0
        : double.parse((0.1 + (entries.length % 8) * 0.1).toStringAsFixed(2));
    _addEntry(
      SumoEntry(
        playerId: NpcEngineService.npcPlayerId(npc.userId),
        name: npc.displayName,
        colorValue: territoryColorForSeat(entries.length).toARGB32(),
        starsAmount: npcStars,
        gramAmount: npcGram,
        normalizedValue: sumoNormalizedValue(
          starsAmount: npcStars,
          gramAmount: npcGram,
          starRate: rates.starRate,
          gramRate: rates.gramRate,
        ),
        isNpc: true,
        avatarAssetPath: npc.avatarAssetPath,
      ),
    );
    return true;
  }

  void _fillNpcHarness() {
    while (entries.length < config.npcHarnessCount) {
      if (!_spawnNpcFighter()) break;
    }
  }

  void _startLobbyTicker() {
    _lobbyTimer?.cancel();
    _lobbyTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      syncClock();
    });
  }

  Future<void> _cancelAndRefund() async {
    if (phase != SumoPhase.waiting) return;
    phase = SumoPhase.cancelled;
    statusText = 'Round cancelled — refunded';
    final local = entries.where((e) => e.isLocal);
    for (final entry in local) {
      await applyBalanceDelta(
        starsDelta: entry.starsAmount,
        gramDelta: entry.gramAmount,
      );
    }
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    await _newRound();
  }

  void _beginFight() {
    if (phase == SumoPhase.alerting ||
        phase == SumoPhase.gateOpen ||
        phase == SumoPhase.finished) {
      return;
    }
    _lobbyTimer?.cancel();
    _countdownTimer?.cancel();
    _engine ??= SumoEscapeEngine(config: config, seed: serverSeed);
    final engine = _engine!;
    balls = engine.spawnBalls(entries);
    engine.launchTowardCenter(balls);
    phase = SumoPhase.alerting;
    gateCycle = 1;
    elapsed = 0;
    tick = 0;
    _openAlert();
    _simTimer?.cancel();
    _accum = 0;
    _lastSimAt = DateTime.now();
    _simTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      final now = DateTime.now();
      final last = _lastSimAt ?? now;
      _lastSimAt = now;
      var delta = now.difference(last).inMicroseconds / 1e6;
      if (delta > 0.05) delta = 0.05;
      _accum += delta;
      var steps = 0;
      while (_accum >= SumoEscapeEngine.dt && steps < 8) {
        _stepFight();
        _accum -= SumoEscapeEngine.dt;
        steps++;
      }
      notifyListeners();
    });
  }

  void _openAlert() {
    final engine = _engine!;
    final remaining = balls.where((b) => !b.escaped).length;
    final alertSec = config.gateAlertMinSec +
        (config.gateAlertMaxSec - config.gateAlertMinSec) *
            (0.35 + (gateCycle % 3) * 0.2);
    gate = engine.pickGate(
      balls: balls,
      recentEscapes: escapeLog,
      remaining: remaining,
      elapsed: elapsed,
      gateCycle: gateCycle,
      alerting: true,
      open: false,
    );
    phase = SumoPhase.alerting;
    phaseLeft = alertSec.clamp(config.gateAlertMinSec, config.gateAlertMaxSec);
    statusText = 'Gate warning: ${gate!.wall.name}';
    gateSchedule.add({
      'cycle': gateCycle,
      'event': 'alert',
      'gate': gate!.toJson(),
      'elapsed': elapsed,
    });
  }

  void _openGate() {
    if (gate == null) return;
    gate = SumoGateOpening(
      startPerimeter: gate!.startPerimeter,
      length: gate!.length,
      wall: gate!.wall,
      alerting: false,
      open: true,
    );
    phase = SumoPhase.gateOpen;
    phaseLeft = config.gateIntervalMinSec +
        (config.gateIntervalMaxSec - config.gateIntervalMinSec) *
            ((gateCycle % 2 == 0) ? 0.35 : 0.8);
    statusText = 'Gate open: ${gate!.wall.name}';
    gateSchedule.add({
      'cycle': gateCycle,
      'event': 'open',
      'gate': gate!.toJson(),
      'elapsed': elapsed,
    });
  }

  void _stepFight() {
    if (phase != SumoPhase.alerting && phase != SumoPhase.gateOpen) return;
    final engine = _engine!;
    tick++;
    elapsed += SumoEscapeEngine.dt;
    phaseLeft -= SumoEscapeEngine.dt;
    engine.step(balls, gate);
    if (gate?.open == true) {
      escapeLog.addAll(engine.collectEscapes(balls, gate, tick));
    }
    final winner = engine.winnerId(balls);
    if (winner != null) {
      unawaited(_finish(winner));
      return;
    }
    if (phaseLeft > 0) return;
    if (phase == SumoPhase.alerting) {
      _openGate();
    } else {
      gateCycle++;
      _openAlert();
    }
  }

  Future<void> _finish(String winner) async {
    if (_busyPayout || phase == SumoPhase.finished) return;
    _busyPayout = true;
    _simTimer?.cancel();
    phase = SumoPhase.finished;
    winnerId = winner;
    final rake = (config.houseRakePercent / 100).clamp(0.0, 0.5);
    final payStars = (potStars * (1 - rake)).round();
    final payGram =
        double.parse((potGram * (1 - rake)).toStringAsFixed(4));
    final winnerEntry = entries.firstWhere((e) => e.playerId == winner);
    statusText = '${winnerEntry.name} wins the pot';
    if (winnerEntry.isLocal) {
      await applyBalanceDelta(starsDelta: payStars, gramDelta: payGram);
    }
    final canonical = {
      'roundId': roundId,
      'serverSeedHash': serverSeedHash,
      'mode': mode.name,
      'rates': rates.toJson(),
      'config': config.toJson(),
      'entries': entries.map((e) => e.toJson()).toList(),
      'gateSchedule': gateSchedule,
      'escapeLog': escapeLog.map((e) => e.toJson()).toList(),
      'winnerId': winner,
      'potStars': potStars,
      'potGram': potGram,
    };
    lastProof = SumoRoundProof(
      roundId: roundId,
      serverSeed: serverSeed,
      serverSeedHash: serverSeedHash,
      mode: mode.name,
      rates: rates,
      config: config.toJson(),
      entries: entries.map((e) => e.toJson()).toList(),
      gateSchedule: List.of(gateSchedule),
      escapeLog: escapeLog.map((e) => e.toJson()).toList(),
      winnerId: winner,
      potStars: potStars,
      potGram: potGram,
      proofHash: hashSumoProof(canonical),
    );
    await repository.saveProof(lastProof!);
    history.insert(0, lastProof!);
    if (winnerEntry.isLocal) {
      final stake = mode == SumoMode.gram
          ? winnerEntry.gramAmount
          : winnerEntry.starsAmount.toDouble();
      final winAmount =
          mode == SumoMode.gram ? payGram : payStars.toDouble();
      final multiplier = stake <= 0 ? 0.0 : winAmount / stake;
      unawaited(DailyBigWinRecorder.save(_buildSumoReplay(
        proof: lastProof!,
        bet: stake,
        winAmount: winAmount,
        multiplier: multiplier,
        winnerName: winnerEntry.name,
      )));
    }
    notifyListeners();
    _busyPayout = false;
  }

  Future<void> playAgain() async {
    if (phase != SumoPhase.finished && phase != SumoPhase.cancelled) return;
    await _newRound();
  }

  GameReplayRecord _buildSumoReplay({
    required SumoRoundProof proof,
    required double bet,
    required double winAmount,
    required double multiplier,
    required String winnerName,
  }) {
    final names = {
      for (final e in proof.entries)
        e['playerId'] as String? ?? '': e['name'] as String? ?? 'player',
    };
    return GameReplayRecord(
      gameId: 'sumo_escape',
      roundId: proof.roundId,
      serverSeedHash: proof.serverSeedHash,
      clientSeed: 'sumo',
      nonce: proof.escapeLog.length,
      bet: bet,
      winAmount: winAmount,
      multiplier: multiplier,
      proofHash: proof.proofHash,
      steps: [
        ReplayStepEvent(
          type: 'setup',
          delayMs: 240,
          payload: {'players': proof.entries.length},
        ),
        for (final event in proof.escapeLog)
          ReplayStepEvent(
            type: 'escape',
            delayMs: 280,
            payload: {
              'label':
                  '${names[event['playerId']] ?? event['playerId']} escaped ${event['wall']}',
            },
          ),
        ReplayStepEvent(
          type: 'winner',
          delayMs: 420,
          payload: {'name': winnerName},
        ),
      ],
    );
  }

  String exportProofJson({SumoRoundProof? proof}) {
    final target = proof ?? lastProof;
    if (target == null) {
      return const JsonEncoder.withIndent('  ').convert({
        'history': history.map((h) => h.toJson()).toList(),
      });
    }
    return const JsonEncoder.withIndent('  ').convert(target.toJson());
  }

  Future<int> runNpcStress({int rounds = 30, int ballsCount = 200}) async {
    var completed = 0;
    for (var r = 0; r < rounds; r++) {
      final seed = 'stress_${r}_$ballsCount';
      final engine = SumoEscapeEngine(config: config, seed: seed);
      final fake = List<SumoEntry>.generate(ballsCount, (i) {
        return SumoEntry(
          playerId: 'npc_$i',
          name: 'NPC $i',
          colorValue: 0xFF22D3EE,
          starsAmount: 5 + (i % 20),
          gramAmount: 0,
          normalizedValue: 0.05 + (i % 20) * 0.01,
          isNpc: true,
        );
      });
      final simBalls = engine.spawnBalls(fake);
      engine.launchTowardCenter(simBalls);
      var gateNow = engine.pickGate(
        balls: simBalls,
        recentEscapes: const [],
        remaining: simBalls.length,
        elapsed: 0,
        gateCycle: 1,
        alerting: false,
        open: true,
      );
      for (var t = 0; t < 120 * 8; t++) {
        engine.step(simBalls, gateNow);
        engine.collectEscapes(simBalls, gateNow, t);
        if (engine.winnerId(simBalls) != null) break;
        if (t % 240 == 0) {
          gateNow = engine.pickGate(
            balls: simBalls,
            recentEscapes: const [],
            remaining: simBalls.where((b) => !b.escaped).length,
            elapsed: t / 120,
            gateCycle: 1 + t ~/ 240,
            alerting: false,
            open: true,
          );
        }
      }
      completed++;
    }
    return completed;
  }

  @override
  void dispose() {
    _lobbyTimer?.cancel();
    _countdownTimer?.cancel();
    _simTimer?.cancel();
    super.dispose();
  }
}
