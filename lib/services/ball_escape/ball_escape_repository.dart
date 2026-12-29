import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:terna/core/network/api_client.dart';
import 'package:terna/core/network/network_log.dart';
// import 'package:terna/core/network/api_client.dart';
// import 'package:terna/core/network/network_log.dart';
import 'package:terna/models/ball_escape/ball_escape_models.dart';

/// Repository handling Ball Escape round start, cryptographic seed signing and win claims
class BallEscapeRepository {
  final ApiClient _apiClient = ApiClient();

  double _userStarBalance = 1000.0;
  int _localRoundCounter = 5000;

  double get userStarBalance => _userStarBalance;

  void addBalance(double amount) {
    _userStarBalance += amount;
  }

  bool debitBalance(double amount) {
    if (_userStarBalance >= amount) {
      _userStarBalance -= amount;
      return true;
    }
    return false;
  }

  /// Requests a new round from the server or falls back to local cryptographic signing
  Future<({int roundId, String serverSeed, String sig, double newBalance})> startRound({
    required double bet,
    required BallEscapeDifficulty difficulty,
    String playerId = 'current_user',
  }) async {
    try {
      final res = await _apiClient.post(
        '/api/ball-escape/start',
        body: {
          'bet': bet,
          'difficulty': difficulty.name,
          'currency': 'stars',
        },
      ).timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final roundId = data['roundId'] as int;
        final serverSeed = data['serverSeed'] as String;
        final sig = data['sig'] as String;
        final serverBal = (data['updatedBalance'] as num?)?.toDouble() ?? _userStarBalance;
        _userStarBalance = serverBal;

        NetworkLog.write('BallEscapeRepo', 'Server round started: #$roundId, balance=$serverBal');

        return (
          roundId: roundId,
          serverSeed: serverSeed,
          sig: sig,
          newBalance: serverBal,
        );
      }
    } catch (e) {
      NetworkLog.write('BallEscapeRepo', 'Server offline, using local cryptographic fallback: $e');
    }

    // Local fallback: deduct balance and generate cryptographically signed seed
    _localRoundCounter++;
    _userStarBalance = math.max(0.0, _userStarBalance - bet);

    final randomInt = math.Random().nextInt(9999999);
    final fallbackSeed = 'local_seed_${_localRoundCounter}_${DateTime.now().microsecondsSinceEpoch}_$randomInt';
    final hmac = Hmac(sha256, utf8.encode('local_ball_escape_secret_key'));
    final sig = hmac.convert(utf8.encode('$_localRoundCounter:$fallbackSeed:$bet')).toString();

    return (
      roundId: _localRoundCounter,
      serverSeed: fallbackSeed,
      sig: sig,
      newBalance: _userStarBalance,
    );
  }

  /// Claims round win payout on the server or resolves locally
  Future<({double payout, double newBalance})> claimRound({
    required int roundId,
    required String serverSeed,
    required String sig,
    required double multiplier,
    required bool isWin,
    required double bet,
    String playerId = 'current_user',
  }) async {
    final expectedPayout = isWin ? quantize(bet * multiplier) : 0.0;

    try {
      final res = await _apiClient.post(
        '/api/ball-escape/claim',
        body: {
          'roundId': roundId,
          'serverSeed': serverSeed,
          'sig': sig,
          'multiplier': multiplier,
          'isWin': isWin,
          'bet': bet,
        },
      ).timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final payout = (data['payoutAtomic'] as num?)?.toDouble() ?? expectedPayout;
        final serverBal = (data['updatedBalance'] as num?)?.toDouble() ?? (_userStarBalance + payout);
        _userStarBalance = serverBal;

       NetworkLog.write('BallEscapeRepo', 'Server round claimed: #$roundId, payout=$payout, balance=$serverBal');
        return (payout: payout, newBalance: serverBal);
      }
    } catch (e) {
      NetworkLog.write('BallEscapeRepo', 'Server offline for claim, crediting locally: $e');
    }

    _userStarBalance += expectedPayout;
    return (payout: expectedPayout, newBalance: _userStarBalance);
  }
}
