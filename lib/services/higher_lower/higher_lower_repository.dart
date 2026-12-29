import 'package:terna/models/assets_type.dart';

import '../../models/higher_lower/higher_lower_models.dart';
import '../api/gateway_api_service.dart';

/// Repository managing user balance, betting transactions, and round history for Higher or Lower.
/// Supports edge Cloudflare Worker Gateway API synchronization with graceful local offline demo fallback.
class HigherLowerRepository {
  final GatewayApiService _api = GatewayApiService();

  int _starsBalance = 100;
  double _gramBalance = 10.0;

  int get starsBalance => _starsBalance;
  double get gramBalance => _gramBalance;

  final List<HigherLowerRoundHistory> _history = [];
  List<HigherLowerRoundHistory> get history => List.unmodifiable(_history);

  /// Deducts bet amount from the specified currency balance
  bool debitBet(double amount, Currency currency) {
    if (currency == Currency.stars) {
      final stars = amount.round();
      if (_starsBalance >= stars) {
        _starsBalance -= stars;
        return true;
      }
      return false;
    } else {
      if (_gramBalance >= amount) {
        _gramBalance = double.parse((_gramBalance - amount).toStringAsFixed(3));
        return true;
      }
      return false;
    }
  }

  /// Credits collected winnings to user balance
  void creditWin(double amount, Currency currency) {
    if (currency == Currency.stars) {
      _starsBalance += amount.round();
    } else {
      _gramBalance = double.parse((_gramBalance + amount).toStringAsFixed(3));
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
  Future<Map<String, dynamic>?> syncStartOnGateway(double betAmount, Currency currency) async {
    try {
      final res = await _api.startHigherLower(
        currency: currency == Currency.stars ? 'stars' : '💎',
        betAmount: betAmount,
      );
      if (res['starsBalance'] != null) {
        _starsBalance = (res['starsBalance'] as num).toInt();
      }
      if (res['gramBalance'] != null) {
        _gramBalance = (res['gramBalance'] as num).toDouble();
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
        _starsBalance = (res['starsBalance'] as num).toInt();
      }
      if (res['gramBalance'] != null) {
        _gramBalance = (res['gramBalance'] as num).toDouble();
      }
      return res;
    } catch (_) {
      return null;
    }
  }
}
