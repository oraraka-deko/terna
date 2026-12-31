import 'package:terna/core/daily_big_win_policy.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/services/core/daily_big_wins_store.dart';

class DailyBigWinRecorder {
  DailyBigWinRecorder._();

  static final DailyBigWinsStore store = DailyBigWinsStore();

  static Future<void> save(GameReplayRecord record) {
    if (record.multiplier < DailyBigWinPolicy.minMultiplierToSave) {
      return Future<void>.value();
    }
    return store.addRecord(record);
  }
}
