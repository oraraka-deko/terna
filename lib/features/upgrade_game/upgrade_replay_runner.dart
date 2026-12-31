import 'package:flutter/material.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/showcase_replay_driver.dart';

class UpgradeReplayRunner extends ShowcaseReplayDriver {
  double roll = 0;
  double chance = 0;
  bool won = false;
  String targetName = '';

  @override
  String get gameId => 'upgrade';

  @override
  Future<void> play(GameReplayRecord record) async {
    beginPlayback();
    roll = 0;
    chance = 0;
    won = false;
    targetName = '';
    notifyListeners();
    for (final step in record.steps) {
      if (isStopped) break;
      if (step.type == 'spin') {
        chance = (step.payload['winChancePercent'] as num?)?.toDouble() ?? 0;
        targetName = step.payload['targetName'] as String? ?? '';
        notifyListeners();
        await waitMs(step.delayMs);
        roll = (step.payload['rollPercentile'] as num?)?.toDouble() ?? 0;
        won = step.payload['won'] as bool? ?? false;
        notifyListeners();
      } else {
        await waitMs(step.delayMs);
      }
    }
  }

  @override
  Widget buildStage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 180,
            height: 180,
            child: CircularProgressIndicator(
              value: (roll / 100).clamp(0.0, 1.0),
              strokeWidth: 12,
              color: won ? const Color(0xFF4ADE80) : const Color(0xFFF97316),
              backgroundColor: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            won ? 'UPGRADE HIT' : 'UPGRADE MISS',
            style: TextStyle(
              color: won ? const Color(0xFF4ADE80) : const Color(0xFFF97316),
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$targetName   roll ${roll.toStringAsFixed(1)} / ${chance.toStringAsFixed(1)}%',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
