import 'package:terna/core/game_replay_models.dart';

/// Per-game playback adapter. Each engine implements this once.
abstract class GameReplayDriver {
  String get gameId;

  Future<void> play(GameReplayRecord record);

  void stop();
}

/// Sequential replay runner. Set [loop] to cycle a showcase list until [stop].
class GameReplayOrchestrator {
  GameReplayOrchestrator({
    required this.drivers,
    this.onRecordStart,
  });

  final Map<String, GameReplayDriver> drivers;
  final void Function(GameReplayRecord record)? onRecordStart;

  bool _stopped = false;
  bool _running = false;

  bool get isRunning => _running;

  Future<void> playAll(
    List<GameReplayRecord> records, {
    bool loop = false,
  }) async {
    if (records.isEmpty) return;
    _stopped = false;
    _running = true;
    try {
      do {
        for (final record in records) {
          if (_stopped) return;
          final driver = drivers[record.gameId];
          if (driver == null) continue;
          onRecordStart?.call(record);
          await driver.play(record);
        }
      } while (loop && !_stopped);
    } finally {
      _running = false;
    }
  }

  void stop() {
    _stopped = true;
    for (final driver in drivers.values) {
      driver.stop();
    }
  }
}
