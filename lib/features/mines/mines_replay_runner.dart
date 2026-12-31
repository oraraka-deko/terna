import 'package:flutter/material.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/showcase_replay_driver.dart';

class MinesReplayRunner extends ShowcaseReplayDriver {
  int dimension = 3;
  final Set<int> revealed = {};
  final Set<int> mines = {};
  int? exploded;
  bool showMines = false;

  @override
  String get gameId => 'mines';

  @override
  Future<void> play(GameReplayRecord record) async {
    beginPlayback();
    revealed.clear();
    mines.clear();
    exploded = null;
    showMines = false;
    notifyListeners();

    for (final step in record.steps) {
      if (isStopped) break;
      if (step.type == 'setup') {
        dimension = (step.payload['dimension'] as num?)?.toInt() ?? 3;
        mines.addAll(((step.payload['mines'] as List?) ?? [])
            .map((e) => (e as num).toInt()));
      } else if (step.type == 'tile_reveal') {
        revealed.add((step.payload['index'] as num).toInt());
      } else if (step.type == 'explode') {
        exploded = (step.payload['index'] as num?)?.toInt();
        showMines = true;
      } else if (step.type == 'cashout') {
        showMines = true;
      }
      notifyListeners();
      await waitMs(step.delayMs);
    }
  }

  @override
  Widget buildStage() {
    final total = dimension * dimension;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: dimension,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: total,
        itemBuilder: (context, i) {
          final isMine = mines.contains(i);
          final isRevealed = revealed.contains(i);
          final isBoom = exploded == i;
          Color color = const Color(0xFF1E293B);
          String label = '';
          if (isBoom) {
            color = const Color(0xFF7F1D1D);
            label = '💣';
          } else if (isRevealed) {
            color = const Color(0xFF14532D);
            label = '💎';
          } else if (showMines && isMine) {
            color = const Color(0xFF3F1D1D);
            label = '💣';
          }
          return Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            alignment: Alignment.center,
            child: Text(label, style: const TextStyle(fontSize: 22)),
          );
        },
      ),
    );
  }
}

GameReplayRecord buildMinesReplay({
  required int dimension,
  required List<int> mines,
  required List<int> reveals,
  required int? explodedIndex,
  required double bet,
  required double winAmount,
  required double multiplier,
  required bool cashedOut,
}) {
  final nonce = DateTime.now().millisecondsSinceEpoch;
  final steps = <ReplayStepEvent>[
    ReplayStepEvent(
      type: 'setup',
      delayMs: 280,
      payload: {'dimension': dimension, 'mines': mines},
    ),
    for (final index in reveals)
      ReplayStepEvent(
        type: 'tile_reveal',
        delayMs: 320,
        payload: {'index': index},
      ),
    if (explodedIndex != null)
      ReplayStepEvent(
        type: 'explode',
        delayMs: 420,
        payload: {'index': explodedIndex},
      )
    else if (cashedOut)
      const ReplayStepEvent(type: 'cashout', delayMs: 360),
  ];
  return GameReplayRecord(
    gameId: 'mines',
    roundId: 'mines-$nonce',
    serverSeedHash: '',
    clientSeed: 'mines-arena',
    nonce: nonce,
    bet: bet,
    winAmount: winAmount,
    multiplier: multiplier,
    proofHash: '',
    steps: steps,
  );
}
