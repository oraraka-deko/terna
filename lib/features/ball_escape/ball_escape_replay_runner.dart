import 'package:flutter/material.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/showcase_replay_driver.dart';
import 'package:terna/models/ball_escape/ball_escape_models.dart';
import 'package:terna/widgets/ball_escape/ball_escape_canvas_widget.dart';

class BallEscapeReplayRunner extends ShowcaseReplayDriver {
  BallPhysicsFrame? currentFrame;
  final List<BallEscapePoint> trail = [];
  BallEscapeDifficulty difficulty = BallEscapeDifficulty.medium;
  bool isWin = false;
  bool finished = false;

  @override
  String get gameId => 'ball_escape';

  @override
  Future<void> play(GameReplayRecord record) async {
    beginPlayback();
    trail.clear();
    finished = false;
    isWin = record.winAmount > 0;
    notifyListeners();

    for (final step in record.steps) {
      if (isStopped) break;
      if (step.type == 'meta') {
        difficulty = BallEscapeDifficulty.fromString(
          step.payload['difficulty'] as String? ?? 'medium',
        );
      } else if (step.type == 'frame') {
        currentFrame = BallPhysicsFrame.fromJson(step.payload);
        trail.add(BallEscapePoint(currentFrame!.x, currentFrame!.y));
        if (trail.length > 14) trail.removeAt(0);
        notifyListeners();
      }
      await waitMs(step.delayMs);
    }
    finished = true;
    notifyListeners();
  }

  @override
  Widget buildStage() {
    return BallEscapeCanvasWidget(
      currentFrame: currentFrame,
      trail: trail,
      sparks: const [],
      difficulty: difficulty,
      bounceFlashIntensity: currentFrame?.bouncedThisTick == true ? 0.8 : 0,
      isPlaying: !finished,
      isFinished: finished,
      isWin: isWin,
      onToggleSound: () {},
    );
  }
}

GameReplayRecord buildBallEscapeReplay({
  required int roundId,
  required String serverSeed,
  required double bet,
  required double winAmount,
  required double multiplier,
  required BallEscapeSimulationResult result,
}) {
  final steps = <ReplayStepEvent>[
    ReplayStepEvent(
      type: 'meta',
      delayMs: 200,
      payload: {
        'difficulty': result.difficulty.name,
        'isWin': result.isWin,
        'totalBounces': result.totalBounces,
      },
    ),
  ];
  for (var i = 0; i < result.frames.length; i += 4) {
    steps.add(ReplayStepEvent(
      type: 'frame',
      delayMs: 32,
      payload: result.frames[i].toJson(),
    ));
  }
  if (result.frames.isNotEmpty && (result.frames.length - 1) % 4 != 0) {
    steps.add(ReplayStepEvent(
      type: 'frame',
      delayMs: 32,
      payload: result.frames.last.toJson(),
    ));
  }
  return GameReplayRecord(
    gameId: 'ball_escape',
    roundId: 'ball_escape-$roundId',
    serverSeedHash: serverSeed,
    clientSeed: 'ball-escape',
    nonce: roundId,
    bet: bet,
    winAmount: winAmount,
    multiplier: multiplier,
    proofHash: serverSeed,
    steps: steps,
  );
}
