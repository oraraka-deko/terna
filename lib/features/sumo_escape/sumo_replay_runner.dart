import 'package:flutter/material.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/showcase_replay_driver.dart';

class SumoReplayRunner extends ShowcaseReplayDriver {
  String winnerName = '';
  final List<String> escapes = [];
  int remaining = 0;

  @override
  String get gameId => 'sumo_escape';

  @override
  Future<void> play(GameReplayRecord record) async {
    beginPlayback();
    winnerName = '';
    escapes.clear();
    remaining = 0;
    notifyListeners();
    for (final step in record.steps) {
      if (isStopped) break;
      if (step.type == 'setup') {
        remaining = (step.payload['players'] as num?)?.toInt() ?? 0;
      } else if (step.type == 'escape') {
        escapes.add(step.payload['label'] as String? ?? 'escape');
        remaining = (remaining - 1).clamp(0, 99);
      } else if (step.type == 'winner') {
        winnerName = step.payload['name'] as String? ?? '';
      }
      notifyListeners();
      await waitMs(step.delayMs);
    }
  }

  @override
  Widget buildStage() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            winnerName.isEmpty ? 'SUMO REPLAY' : '$winnerName wins',
            style: const TextStyle(
              color: Color(0xFFF97316),
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text('$remaining still in the ring',
              style: const TextStyle(color: Colors.white54)),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              children: [
                for (final line in escapes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(line, style: const TextStyle(color: Colors.white70)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
