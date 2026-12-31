import 'package:flutter/material.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/showcase_replay_driver.dart';

class TowerReplayRunner extends ShowcaseReplayDriver {
  static const rows = 7;
  static const cols = 5;
  final List<List<String>> board =
      List.generate(rows, (_) => List.filled(cols, 'hidden'));

  @override
  String get gameId => 'tower';

  @override
  Future<void> play(GameReplayRecord record) async {
    beginPlayback();
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        board[r][c] = 'hidden';
      }
    }
    notifyListeners();

    for (final step in record.steps) {
      if (isStopped) break;
      if (step.type == 'pick') {
        final row = (step.payload['row'] as num).toInt();
        final col = (step.payload['col'] as num).toInt();
        final trap = step.payload['trap'] as bool? ?? false;
        if (row >= 0 && row < rows && col >= 0 && col < cols) {
          board[row][col] = trap ? 'trap' : 'safe';
        }
      } else if (step.type == 'reveal') {
        final grid = (step.payload['grid'] as List?) ?? [];
        for (var r = 0; r < grid.length && r < rows; r++) {
          final line = grid[r] as List;
          for (var c = 0; c < line.length && c < cols; c++) {
            board[r][c] = line[c].toString();
          }
        }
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
          for (var r = rows - 1; r >= 0; r--)
            Expanded(
              child: Row(
                children: [
                  for (var c = 0; c < cols; c++)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: switch (board[r][c]) {
                            'safe' => const Color(0xFF14532D),
                            'trap' => const Color(0xFF7F1D1D),
                            _ => const Color(0xFF1E293B),
                          },
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          switch (board[r][c]) {
                            'safe' => '◆',
                            'trap' => '✖',
                            _ => '',
                          },
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
