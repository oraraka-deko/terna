import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:terna/core/daily_big_win_recorder.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/game_ui_config.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/models/tower_game/tower_game_models.dart';
import 'package:terna/services/haptic.dart';
import 'package:terna/services/tower_game/tower_audio_service.dart';
import 'package:terna/services/tower_game/tower_game_repository.dart';

class TowerGameViewModel extends ChangeNotifier {
  final TowerGameRepository repository;
  final void Function(UserInventory) onInventoryChanged;

  UserInventory inventory;

  TowerGameViewModel({
    required this.repository,
    required this.inventory,
    required this.onInventoryChanged,
  }) {
    _resetBoard();
  }

  TowerDifficulty difficulty = TowerDifficulty.medium;
  final TowerAdminConfig adminConfig = const TowerAdminConfig();
  final GameUiConfig uiConfig = GameUiConfig.forGame('tower');
  final List<Map<String, dynamic>> _replayPicks = [];
  Currency currency = Currency.gram;   // ← shared type
  double betAmount = 0.2;

  // Active game state
  bool isPlaying = false;
  bool isProcessing = false;
  int currentRow = 0; // 0 (bottom) to 6 (top)
  double currentMultiplier = 1.0;
  String? serverSeedHash;

  // Visual board: 7 rows x 5 columns
  late List<List<TowerTileState>> board;

  // Secret underlying grid (hidden during active run)
  List<List<TowerTileStatus>> _secretGrid = [];

  // Outcome banner state
  TowerOutcome? lastOutcome;

double get gramBalance => inventory.gramBalance;
  int get starsBalance => inventory.starsBalance;

  void _updateBalances({double? gramDelta, int? starsDelta}) {
    inventory = inventory.copyWith(
      gramBalance: gramDelta != null
          ? max(0.0, inventory.gramBalance + gramDelta)
          : inventory.gramBalance,
      starsBalance: starsDelta != null
          ? max(0, inventory.starsBalance + starsDelta)
          : inventory.starsBalance,
    );
    onInventoryChanged(inventory);
  }

  void setCurrency(Currency newCurr) {          // ← shared type
    if (isPlaying) return;
    currency = newCurr;
    if (currency == Currency.stars && betAmount < 10) {
      betAmount = 20.0;
    } else if (currency == Currency.gram && betAmount > 10) {
      betAmount = 0.2;
    }
    TowerAudioService.playClick();
    notifyListeners();
  }

  void setMaxBet() {
    if (isPlaying) return;
    if (currency == Currency.gram) {
      betAmount = double.parse(gramBalance.toStringAsFixed(2));
    } else {
      betAmount = starsBalance.toDouble();
    }
    TowerAudioService.playClick();
    notifyListeners();
  }

  void startGame() {
    if (isPlaying || isProcessing) return;

    final currentBal = currency == Currency.gram
        ? gramBalance
        : starsBalance.toDouble();

    if (currentBal < betAmount || betAmount <= 0) {
      TowerAudioService.playBust();
      return;
    }

    isProcessing = true;
    lastOutcome = null;
    _resetBoard();

    // Deduct bet
    if (currency == Currency.gram) {
      _updateBalances(gramDelta: -betAmount);
    } else {
      _updateBalances(starsDelta: -betAmount.toInt());
    }

    _secretGrid = repository.generateGrid(difficulty);
    final seedString =
        'tower_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(999999)}';
    serverSeedHash = repository.generateSeedHash(seedString);

    currentRow = 0;
    currentMultiplier = 1.0;
    _replayPicks.clear();
    isPlaying = true;
    isProcessing = false;

    TowerAudioService.playClick();
    notifyListeners();
  }

  void pickTile(int rowIndex, int colIndex) {
    if (!isPlaying || isProcessing || rowIndex != currentRow) return;

    isProcessing = true;
    final isTrap = _secretGrid[rowIndex][colIndex] == TowerTileStatus.trap;

    _replayPicks.add({'row': rowIndex, 'col': colIndex, 'trap': isTrap});

    if (isTrap) {
      TowerAudioService.playBust();
      isPlaying = false;
      lastOutcome = TowerOutcome(
        won: false,
        amount: betAmount,
        currency: currency,
      );
      _revealFullBoard(pickedRow: rowIndex, pickedCol: colIndex);
      isProcessing = false;
      notifyListeners();
      return;
    } else {
      final multipliers = difficulty.multipliers;
      currentMultiplier = multipliers[rowIndex];

      board[rowIndex][colIndex] = const TowerTileState(
        status: TowerTileStatus.safe,
        isPicked: true,
      );

      if (rowIndex == TowerGameRepository.rows - 1) {
        // Grand win
        final payout = cashoutValue;
        if (currency == Currency.gram) {
          _updateBalances(gramDelta: payout);
        } else {
          _updateBalances(starsDelta: payout.toInt());
        }

        TowerAudioService.playGrandWin();
        isPlaying = false;
        lastOutcome = TowerOutcome(
          won: true,
          amount: payout,
          currency: currency,
          isGrandWin: true,
        );
        _revealFullBoard();
        _saveTowerReplay(won: true, winAmount: payout, multiplier: currentMultiplier);
        isProcessing = false;
        notifyListeners();
      } else {
        TowerAudioService.playStepSafe();
        currentRow = rowIndex + 1;
        isProcessing = false;
        notifyListeners();
      }
    }
  }

  void cashOut() {
    if (!isPlaying || isProcessing || currentRow == 0) return;

    isProcessing = true;
    final payout = cashoutValue;

    if (currency == Currency.gram) {
      _updateBalances(gramDelta: payout);
    } else {
      _updateBalances(starsDelta: payout.toInt());
    }

    TowerAudioService.playCashOut();
    isPlaying = false;
    lastOutcome = TowerOutcome(
      won: true,
      amount: payout,
      currency: currency,
    );
    _revealFullBoard();
    _saveTowerReplay(
      won: true,
      winAmount: payout,
      multiplier: currentMultiplier,
    );
    isProcessing = false;
    notifyListeners();
  }
  double get cashoutValue {
    if (currency == Currency.gram) {
      return double.parse((betAmount * currentMultiplier).toStringAsFixed(2));
    } else {
      return (betAmount * currentMultiplier).roundToDouble();
    }
  }

  void _resetBoard() {
    board = List.generate(
      TowerGameRepository.rows,
      (_) => List.generate(
        TowerGameRepository.cols,
        (_) => const TowerTileState(status: TowerTileStatus.hidden),
      ),
    );
  }

  // --- Setting Actions ---

  void setDifficulty(TowerDifficulty newDiff) {
    if (isPlaying) return;
    difficulty = newDiff;
   // HapticFeedbackService.tap();
    TowerAudioService.playClick();
    notifyListeners();
  }


  void setBetAmount(double val) {
    if (isPlaying) return;
    betAmount = max(0.0, val);
    notifyListeners();
  }

  void incrementBet() {
    if (isPlaying) return;
    if (currency == Currency.gram) {
      betAmount = double.parse((betAmount + 0.1).toStringAsFixed(2));
    } else {
      betAmount = betAmount + 10;
    }
   // HapticFeedbackService.tap();
    TowerAudioService.playClick();
    notifyListeners();
  }

  void decrementBet() {
    if (isPlaying) return;
    if (currency == Currency.gram) {
      betAmount = max(0.1, double.parse((betAmount - 0.1).toStringAsFixed(2)));
    } else {
      betAmount = max(10.0, betAmount - 10);
    }
   // HapticFeedbackService.tap();
    TowerAudioService.playClick();
    notifyListeners();
  }

  void setQuickChip(double chip) {
    if (isPlaying) return;
    if (currency == Currency.gram) {
      betAmount = double.parse((chip / 100.0).toStringAsFixed(2));
    } else {
      betAmount = chip;
    }
   // HapticFeedbackService.tap();
    TowerAudioService.playClick();
    notifyListeners();
  }

  // --- Core Gameplay Actions ---




  void _saveTowerReplay({
    required bool won,
    required double winAmount,
    required double multiplier,
  }) {
    if (!won) return;
    final grid = [
      for (final row in _secretGrid) [for (final cell in row) cell.name],
    ];
    unawaited(DailyBigWinRecorder.save(GameReplayRecord(
      gameId: 'tower',
      roundId: 'tower-${DateTime.now().millisecondsSinceEpoch}',
      serverSeedHash: serverSeedHash ?? '',
      clientSeed: 'tower',
      nonce: _replayPicks.length,
      bet: betAmount,
      winAmount: winAmount,
      multiplier: multiplier,
      proofHash: serverSeedHash ?? '',
      steps: [
        for (final pick in _replayPicks)
          ReplayStepEvent(type: 'pick', delayMs: 280, payload: pick),
        ReplayStepEvent(type: 'reveal', delayMs: 360, payload: {'grid': grid}),
      ],
    )));
  }

  void _revealFullBoard({int? pickedRow, int? pickedCol}) {
    for (var r = 0; r < TowerGameRepository.rows; r++) {
      for (var c = 0; c < TowerGameRepository.cols; c++) {
        final isSelectedPick = (r == pickedRow && c == pickedCol) || board[r][c].isPicked;
        board[r][c] = TowerTileState(
          status: _secretGrid[r][c],
          isPicked: isSelectedPick,
        );
      }
    }
  }
}

