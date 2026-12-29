import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/models/territory_game/territory_models.dart';
import 'package:terna/services/territory_game/deterministic_random.dart';
import 'package:terna/services/territory_game/npc_engine_service.dart';
import 'package:terna/services/territory_game/territory_slicing_service.dart';
import 'package:terna/services/territory_game/territory_physics_service.dart';

/// Repository managing Territory PvP rounds, user inventory, and game history.
class TerritoryGameRepository {
  UserInventory _inventory;

  TerritoryGameRepository({UserInventory inventory = const UserInventory()})
    : _inventory = inventory {
    _initDemoHistory();
  }

  UserInventory get inventory => _inventory;
  double get usergramBalance => _inventory.gramBalance;
  int get userStarsBalance => _inventory.starsBalance;

  int _roundCounter = 10842;
  final List<RoundHistoryRecord> _historyRecords = [];

  List<RoundHistoryRecord> get historyRecords =>
      List.unmodifiable(_historyRecords);

  void _initDemoHistory() {
    // PLACEHOLDER: Initial historical rounds for instant video playback testing
    final demoPlayers = [
      PlayerBet(
        playerId: 'user_demo_1',
        username: '@amsexyledy',
        avatar: 'assets/npc/avatars/7660412004.jpg',
        color: kVibrantTerritoryColors[0],
        currency: '💎',
        amount: 1.5,
        totalBet: 15.0,
        winProbability: 0.60,
        isPlaceholder: true,
      ),
      PlayerBet(
        playerId: 'user_demo_2',
        username: '@Jevga22',
        avatar: 'assets/npc/avatars/1965297855.jpg',
        color: kVibrantTerritoryColors[1],
        currency: '💎',
        amount: 1.0,
        totalBet: 10.0,
        winProbability: 0.40,
        isPlaceholder: true,
      ),
    ];

    const demoSeed = 10841;
    final territories = TerritorySlicingService.computeProportionalTerritories(
      demoPlayers,
      seed: demoSeed,
    );
    final traj = TerritoryPhysicsService.simulateAirHockeyFlight(
      seed: demoSeed,
      winnerPlayerId: 'user_demo_1',
      territories: territories,
      durationMs: 8000.0,
    );

    _historyRecords.add(
      RoundHistoryRecord(
        roundId: demoSeed,
        winner: RoundWinner(
          playerId: 'user_demo_1',
          username: '@amsexyledy',
          avatar: 'assets/npc/avatars/7660412004.jpg',
          color: kVibrantTerritoryColors[0],
          payoutTon: 2.375,
          payoutStars: 0,
          winnerPercentage: 60.0,
        ),
        players: demoPlayers,
        totalPotTon: 2.5,
        totalPotStars: 0,
        trajectory: traj,
        serverSeedHash:
            'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
        revealedServerSeed: 'territory_seed_round_10841_secret_proven_fair',
        timestamp: DateTime.now().subtract(const Duration(minutes: 2)),
        isPlaceholder: true,
      ),
    );
  }

  /// Creates a new fresh round state
  CurrentRoundState createNewRound() {
    _roundCounter++;
    final prng = DeterministicRandom(_roundCounter * 1000003 + 7);
    final seedNum = prng.nextInt(9999999);
    final rawSeed = 'territory_round_${_roundCounter}_$seedNum';
    final seedHash = sha256.convert(utf8.encode(rawSeed)).toString();

    // Initial table with 1 or 2 NPC bets to keep the arena warm
    final initialNpcBet = NpcEngineService.generateNpcBet(seatIndex: 0);
    final openingBets =
        initialNpcBet != null ? <PlayerBet>[initialNpcBet] : <PlayerBet>[];

    return CurrentRoundState(
      roundId: _roundCounter,
      status: RoundStatus.bettingOpen,
      bets: openingBets,
      totalPotTon: initialNpcBet != null && initialNpcBet.currency == '💎'
          ? initialNpcBet.amount
          : 0.0,
      totalPotStars: initialNpcBet != null && initialNpcBet.currency == 'stars'
          ? initialNpcBet.amount.toInt()
          : 0,
      timeRemainingMs: 15000,
      serverSeedHash: seedHash,
      revealedServerSeed: rawSeed,
      poolTier: 'STANDARD',
      isBettingClosed: false,
    );
  }

  /// Deducts bet from user balance
  bool debitUserBalance(String currency, double amount) {
    if (currency == '💎') {
      if (_inventory.gramBalance < amount) return false;
      _setInventory(
        _inventory.copyWith(
          gramBalance: double.parse(
            (_inventory.gramBalance - amount).toStringAsFixed(3),
          ),
        ),
      );
      return true;
    } else {
      final intStars = amount.toInt();
      if (_inventory.starsBalance < intStars) return false;
      _setInventory(
        _inventory.copyWith(starsBalance: _inventory.starsBalance - intStars),
      );
      return true;
    }
  }

  /// Credits payout to user balance
  void creditUserPayout(double ton, int stars) {
    if (ton > 0) {
      _setInventory(
        _inventory.copyWith(
          gramBalance: double.parse(
            (_inventory.gramBalance + ton).toStringAsFixed(3),
          ),
        ),
      );
    }
    if (stars > 0) {
      _setInventory(
        _inventory.copyWith(starsBalance: _inventory.starsBalance + stars),
      );
    }
  }

  void _setInventory(UserInventory inventory) {
    _inventory = inventory;
  }

  /// Archives completed round to history
  void archiveRound(RoundHistoryRecord record) {
    _historyRecords.insert(0, record);
    if (_historyRecords.length > 50) {
      _historyRecords.removeLast();
    }
  }
}
