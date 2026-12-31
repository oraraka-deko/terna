import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:terna/core/daily_big_win_recorder.dart';
import 'package:terna/core/game_ui_config.dart';
import 'package:terna/features/ball_escape/ball_escape_replay_runner.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/ball_escape/ball_escape_models.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/services/ball_escape/ball_escape_audio_service.dart';
import 'package:terna/services/ball_escape/ball_escape_engine.dart';
import 'package:terna/services/ball_escape/ball_escape_repository.dart';
import 'package:terna/widgets/ball_escape/ball_escape_painter.dart';

/// Manages Ball Escape game logic, animation stepping and state synchronization
class BallEscapeViewModel extends ChangeNotifier {
  final BallEscapeRepository _repository;
    final void Function(UserInventory) onInventoryChanged;
    final void Function(String) showToast;

  UserInventory inventory;

  BallEscapeDifficulty _difficulty = BallEscapeDifficulty.medium;
  Currency _currency = Currency.stars;
  double _betAmount = 10.0;
  bool _isPlaying = false;
  bool _isFinished = false;
  bool _showResultModal = false;

  BallEscapeSimulationResult? _simulationResult;
  int _currentFrameIndex = 0;
  BallPhysicsFrame? _currentFrame;

  final List<BallEscapePoint> _trail = [];
  List<ImpactSpark> _sparks = [];
  double _bounceFlashIntensity = 0.0;

  Timer? _playbackTimer;
  int _lastRoundId = 0;
  String _lastServerSeed = '';
  String _lastSig = '';
  double _lastPayout = 0.0;

  final List<BallEscapeHistoryRecord> _history = [];
  final GameUiConfig uiConfig = GameUiConfig.forGame('ball_escape');

  BallEscapeViewModel({
    BallEscapeRepository? repository,
     required this.inventory,
    required this.onInventoryChanged, required this.showToast,
  })  : _repository = repository ?? BallEscapeRepository()
         {
    _initDefaultState();
  }

  void _initDefaultState() {
    _currentFrame = const BallPhysicsFrame(
      tick: 0,
      time: 0.0,
      x: BallEscapeEngine.centerX,
      y: BallEscapeEngine.centerY,
      vx: 0,
      vy: 0,
      ringAngle: 0.0,
      bounces: 0,
      multiplier: 1.0,
      isEscaped: false,
      ringRadius: BallEscapeEngine.baseRingRadius,
      gapAngle: 0.87,
    );
  }
  double get gramBalance => inventory.gramBalance;
  int get starsBalance => inventory.starsBalance; 
   Currency _selectedCurrency = Currency.gram;

  // Getters
  BallEscapeDifficulty get difficulty => _difficulty;
  Currency get currency => _currency;
  double get betAmount => _betAmount;
  double get userBalance => _currency == Currency.gram
      ? inventory.gramBalance
      : inventory.starsBalance.toDouble();
  bool get isPlaying => _isPlaying;

  void setCurrency(Currency curr) {
    if (_isPlaying) return;
    _currency = curr;
    if (_currency == Currency.gram && _betAmount > 10) {
      _betAmount = 0.2;
    } else if (_currency == Currency.stars && _betAmount < 1) {
      _betAmount = 10.0;
    }
    notifyListeners();
  }
  bool get isFinished => _isFinished;
  bool get showResultModal => _showResultModal;
  BallPhysicsFrame? get currentFrame => _currentFrame;
  List<BallEscapePoint> get trail => List.unmodifiable(_trail);
  List<ImpactSpark> get sparks => List.unmodifiable(_sparks);
  double get bounceFlashIntensity => _bounceFlashIntensity;
  BallEscapeSimulationResult? get simulationResult => _simulationResult;
  double get lastPayout => _lastPayout;
  List<BallEscapeHistoryRecord> get history => List.unmodifiable(_history);

  void setDifficulty(BallEscapeDifficulty diff) {
    if (_isPlaying) return;
    _difficulty = diff;
    notifyListeners();
  }

  void setBetAmount(double bet) {
    if (_isPlaying) return;
    _betAmount = bet;
    notifyListeners();
  }

  void dismissResultModal() {
    _showResultModal = false;
    notifyListeners();
  }
 void _updateBalances({double? gramDelta, int? starsDelta}) {
    inventory = inventory.copyWith(
      gramBalance: gramDelta != null
          ? math.max(0.0, inventory.gramBalance + gramDelta)
          : inventory.gramBalance,
      starsBalance: starsDelta != null
          ? math.max(0, inventory.starsBalance + starsDelta)
          : inventory.starsBalance,
    );
    onInventoryChanged(inventory);
  }

  // void _showToast(String msg) {
  //   ScaffoldMessenger.of(context).showSnackBar(
  //     SnackBar(
  //       content: Text(msg),
  //       backgroundColor: Colors.redAccent,
  //       duration: const Duration(seconds: 2),
  //     ),
  //   );
  // }
  /// Begins a new Ball Escape round
Future<bool> play() async {
  final isGram = _currency == Currency.gram;

  if (isGram) {
    if (inventory.gramBalance < _betAmount) {
      showToast('Insufficient TON balance!');
      return false;
    }

    _updateBalances(gramDelta: -_betAmount);
  } else {
    final bet = _betAmount.round();

    if (inventory.starsBalance < bet) {
      showToast('Insufficient Stars balance!');
      return false;
    }

    _updateBalances(starsDelta: -bet);
  }

  notifyListeners();


    _playbackTimer?.cancel();
    _showResultModal = false;
    _isFinished = false;
    _isPlaying = true;
    _trail.clear();
    _sparks.clear();
    _bounceFlashIntensity = 0.0;
    _currentFrameIndex = 0;
    notifyListeners();

    // 1. Request cryptographic seed from server or fallback ledger
var rm;
try {
  final roundMeta = await _repository.startRound(
    bet: _betAmount,
    difficulty: _difficulty,
  );
  rm=roundMeta;
} catch (e) {
  if (_currency == Currency.gram) {
    _updateBalances(gramDelta:- _betAmount);
  } else {
    _updateBalances(starsDelta:- _betAmount.round());
  }

  _isPlaying = false;
  notifyListeners();
  showToast('Unable to start round. Bet refunded.');
  return false;
}
    _lastRoundId = rm.roundId;
    _lastServerSeed = rm.serverSeed;
    _lastSig = rm.sig;

    // 2. Deterministically simulate the entire 120 Hz flight on client
    final result = BallEscapeEngine.simulate(_lastServerSeed, _difficulty);
    _simulationResult = result;

    if (result.frames.isNotEmpty) {
      _currentFrame = result.frames.first;
      _trail.add(BallEscapePoint(_currentFrame!.x, _currentFrame!.y));
    }

    notifyListeners();

    // 3. Step playback at fixed 16.67ms logical increments (stepping 2 x 120Hz frames per tick)
    _playbackTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      _tickPlayback();
    });

    return true;
  }

  void _tickPlayback() {
    if (_simulationResult == null || !_isPlaying) {
      _playbackTimer?.cancel();
      return;
    }

    final frames = _simulationResult!.frames;

    // Advance 2 frames per 16.67ms (120 Hz / 60 FPS = 2 physics ticks)
    final nextIndex = math.min(_currentFrameIndex + 2, frames.length - 1);

    // Process events in the elapsed frames (bounces, escapes)
    for (int i = _currentFrameIndex + 1; i <= nextIndex; i++) {
      final f = frames[i];
      if (f.bouncedThisTick) {
        BallEscapeAudioService.playBounceChime(f.bounces);
        _bounceFlashIntensity = 1.0;
        _emitSparks(f.x, f.y, f.impactAngle);
      }
      if (f.escapedThisTick) {
        BallEscapeAudioService.playGapEscape();
      }
    }

    _currentFrameIndex = nextIndex;
    _currentFrame = frames[_currentFrameIndex];

    // Update ribbon trail (capped at 14 points)
    _trail.add(BallEscapePoint(_currentFrame!.x, _currentFrame!.y));
    if (_trail.length > 14) {
      _trail.removeAt(0);
    }

    // Decay bounce flash over ~120ms
    if (_bounceFlashIntensity > 0.0) {
      _bounceFlashIntensity = math.max(0.0, _bounceFlashIntensity - 0.14);
    }

    // Update sparks
    _updateSparks();

    // Check if simulation reached the end
    if (_currentFrameIndex >= frames.length - 1) {
      _playbackTimer?.cancel();
      _onSimulationComplete();
    }

    notifyListeners();
  }

  void _emitSparks(double x, double y, double? impactAngle) {
    final random = math.Random();
    final baseAngle = impactAngle ?? 0.0;
    final newSparks = <ImpactSpark>[];

    for (int i = 0; i < 8; i++) {
      final angle = baseAngle + (random.nextDouble() - 0.5) * 1.6;
      final speed = 80.0 + random.nextDouble() * 120.0;
      newSparks.add(ImpactSpark(
        x: x,
        y: y,
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
        life: 1.0,
        color: i % 2 == 0 ? const Color(0xFF60A5FA) : Colors.white,
      ));
    }
    _sparks.addAll(newSparks);
  }

  void _updateSparks() {
    const dtSeconds = 0.016;
    final updated = <ImpactSpark>[];
    for (final s in _sparks) {
      final newLife = s.life - (dtSeconds * 4.5);
      if (newLife > 0.0) {
        updated.add(s.copyWith(
          x: s.x + s.vx * dtSeconds,
          y: s.y + s.vy * dtSeconds,
          life: newLife,
        ));
      }
    }
    _sparks = updated;
  }

  Future<void> _onSimulationComplete() async {
    _isPlaying = false;
    _isFinished = true;

    final isWin = _simulationResult?.isWin ?? false;
    final multiplier = _simulationResult?.finalMultiplier ?? 1.0;

    if (isWin) {
      BallEscapeAudioService.playWin();
      _lastPayout = quantize(_betAmount * multiplier);
if (_currency == Currency.gram) {
  _updateBalances(gramDelta: _lastPayout);
} else {
  _updateBalances(starsDelta: _lastPayout.round());
}    } else {
      BallEscapeAudioService.playLoss();
      _lastPayout = 0.0;
    }

    // Claim win on ledger
    await _repository.claimRound(
      roundId: _lastRoundId,
      serverSeed: _lastServerSeed,
      sig: _lastSig,
      multiplier: multiplier,
      isWin: isWin,
      bet: _betAmount,
    );

    // Add to history
    _history.insert(
      0,
      BallEscapeHistoryRecord(
        roundId: _lastRoundId,
        bet: _betAmount,
        multiplier: multiplier,
        payout: _lastPayout,
        isWin: isWin,
        difficulty: _difficulty,
        timestamp: DateTime.now(),
      ),
    );
    if (_history.length > 20) {
      _history.removeLast();
    }

    if (isWin && _simulationResult != null) {
      unawaited(DailyBigWinRecorder.save(buildBallEscapeReplay(
        roundId: _lastRoundId,
        serverSeed: _lastServerSeed,
        bet: _betAmount,
        winAmount: _lastPayout,
        multiplier: multiplier,
        result: _simulationResult!,
      )));
    }

    // Present result modal
    _showResultModal = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _playbackTimer?.cancel();
    super.dispose();
  }
}
