import 'package:flutter/material.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/showcase_replay_driver.dart';

class CasesReplayRunner extends ShowcaseReplayDriver {
  List<String> reel = [];
  int highlight = 0;
  String wonName = '';
  int colorValue = 0xFFA855F7;

  @override
  String get gameId => 'cases';

  @override
  Future<void> play(GameReplayRecord record) async {
    beginPlayback();
    reel = [];
    highlight = 0;
    wonName = '';
    notifyListeners();
    for (final step in record.steps) {
      if (isStopped) break;
      if (step.type == 'reel') {
        reel = ((step.payload['names'] as List?) ?? [])
            .map((e) => e.toString())
            .toList();
        final winIndex = (step.payload['winIndex'] as num?)?.toInt() ?? 0;
        wonName = step.payload['wonName'] as String? ?? '';
        colorValue = (step.payload['colorValue'] as num?)?.toInt() ?? 0xFFA855F7;
        notifyListeners();
        final frames = winIndex.clamp(8, 40);
        for (var i = 0; i <= frames; i++) {
          if (isStopped) break;
          highlight = reel.isEmpty ? 0 : (i * winIndex / frames).round() % reel.length;
          notifyListeners();
          await waitMs(40 + i * 4);
        }
        highlight = winIndex.clamp(0, reel.isEmpty ? 0 : reel.length - 1);
        notifyListeners();
      }
      await waitMs(step.delayMs);
    }
  }

  @override
  Widget buildStage() {
    final name = reel.isEmpty
        ? wonName
        : reel[highlight.clamp(0, reel.length - 1)];
    return Center(
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF12161E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Color(colorValue), width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('CASE DROP',
                style: TextStyle(
                    color: Colors.white54, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(
              name.isEmpty ? '...' : name,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(colorValue),
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            if (wonName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Won $wonName',
                  style: const TextStyle(color: Colors.white70)),
            ],
          ],
        ),
      ),
    );
  }
}
