import 'package:terna/models/assets_type.dart';
import 'package:terna/models/inventory/user_inventory.dart';

import '../../models/higher_lower/higher_lower_models.dart';
import '../api/gateway_api_service.dart';

/// Repository managing shared user inventory, bets, and round history for Higher or Lower.
/// Gateway synchronization remains optional.
class HigherLowerRepository {
  final GatewayApiService _api = GatewayApiService();

  UserInventory _inventory;

  HigherLowerRepository({UserInventory inventory = const UserInventory()})
    : _inventory = inventory;

  UserInventory get inventory => _inventory;
  int get starsBalance => _inventory.starsBalance;
  double get gramBalance => _inventory.gramBalance;

  final List<HigherLowerRoundHistory> _history = [];
  List<HigherLowerRoundHistory> get history => List.unmodifiable(_history);

  /// Deducts bet amount from the specified currency balance
  bool debitBet(double amount, Currency currency) {
    if (currency == Currency.stars) {
      final stars = amount.round();
      if (_inventory.starsBalance >= stars) {
        _inventory = _inventory.copyWith(
          starsBalance: _inventory.starsBalance - stars,
        );
        return true;
      }
      return false;
    } else {
      if (_inventory.gramBalance >= amount) {
        _inventory = _inventory.copyWith(
          gramBalance: double.parse(
            (_inventory.gramBalance - amount).toStringAsFixed(3),
          ),
        );
        return true;
      }
      return false;
    }
  }

  /// Credits collected winnings to user balance
  void creditWin(double amount, Currency currency) {
    if (currency == Currency.stars) {
      _inventory = _inventory.copyWith(
        starsBalance: _inventory.starsBalance + amount.round(),
      );
    } else {
      _inventory = _inventory.copyWith(
        gramBalance: double.parse(
          (_inventory.gramBalance + amount).toStringAsFixed(3),
        ),
      );
    }
  }

  /// Records finished round into history
  void archiveRound(HigherLowerRoundHistory record) {
    _history.insert(0, record);
    if (_history.length > 50) {
      _history.removeLast();
    }
  }

  /// Optional remote sync with Cloudflare Edge Gateway
  Future<Map<String, dynamic>?> syncStartOnGateway(
    double betAmount,
    Currency currency,
  ) async {
    try {
      final res = await _api.startHigherLower(
        currency: currency == Currency.stars ? 'stars' : '💎',
        betAmount: betAmount,
      );
      if (res['starsBalance'] != null) {
        _inventory = _inventory.copyWith(
          starsBalance: (res['starsBalance'] as num).toInt(),
        );
      }
      if (res['gramBalance'] != null) {
        _inventory = _inventory.copyWith(
          gramBalance: (res['gramBalance'] as num).toDouble(),
        );
      }
      return res;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> syncGuessOnGateway(String call) async {
    try {
      return await _api.guessHigherLower(call);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> syncCashOutOnGateway() async {
    try {
      final res = await _api.cashOutHigherLower();
      if (res['starsBalance'] != null) {
        _inventory = _inventory.copyWith(
          starsBalance: (res['starsBalance'] as num).toInt(),
        );
      }
      if (res['gramBalance'] != null) {
        _inventory = _inventory.copyWith(
          gramBalance: (res['gramBalance'] as num).toDouble(),
        );
      }
      return res;
    } catch (_) {
      return null;
    }
  }
}
