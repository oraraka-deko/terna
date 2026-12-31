import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:terna/core/daily_big_win_policy.dart';
import 'package:terna/core/game_replay_models.dart';

class DailyBigWinsStore {
  static const _prefix = 'daily_big_wins_v1_';

  static String utcDateKey([DateTime? now]) {
    final d = (now ?? DateTime.now()).toUtc();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> addRecord(GameReplayRecord record) async {
    if (record.multiplier < DailyBigWinPolicy.minMultiplierToSave) return;
    final prefs = await SharedPreferences.getInstance();
    await _pruneOld(prefs);

    final dateKey = utcDateKey();
    final records = await _readDate(prefs, dateKey);
    records.removeWhere((r) => r.roundId == record.roundId);
    records.insert(0, record);
    records.sort((a, b) => b.multiplier.compareTo(a.multiplier));
    if (records.length > DailyBigWinPolicy.maxRecordsPerDay) {
      records.removeRange(
        DailyBigWinPolicy.maxRecordsPerDay,
        records.length,
      );
    }
    await prefs.setString(
      '$_prefix$dateKey',
      jsonEncode(records.map((r) => r.toJson()).toList()),
    );
  }

  Future<List<GameReplayRecord>> loadToday({String? gameId}) {
    return loadDate(utcDateKey(), gameId: gameId);
  }

  Future<List<GameReplayRecord>> loadDate(
    String dateKey, {
    String? gameId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final records = await _readDate(prefs, dateKey);
    if (gameId == null) return records;
    return records.where((r) => r.gameId == gameId).toList();
  }

  Future<List<GameReplayRecord>> _readDate(
    SharedPreferences prefs,
    String dateKey,
  ) async {
    final raw = prefs.getString('$_prefix$dateKey');
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => GameReplayRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _pruneOld(SharedPreferences prefs) async {
    final keep = <String>{};
    final today = DateTime.now().toUtc();
    for (var i = 0; i < DailyBigWinPolicy.keepDays; i++) {
      keep.add('$_prefix${utcDateKey(today.subtract(Duration(days: i)))}');
    }
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_prefix) && !keep.contains(key)) {
        await prefs.remove(key);
      }
    }
  }
}
