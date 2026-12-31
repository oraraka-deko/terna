import 'package:flutter_test/flutter_test.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/game_ui_config.dart';

void main() {
  test('ReplayStepEvent JSON round-trip', () {
    const step = ReplayStepEvent(
      type: 'tumble',
      delayMs: 520,
      payload: {'removedPositions': [1, 2, 3]},
    );
    final restored = ReplayStepEvent.fromJson(step.toJson());
    expect(restored.type, step.type);
    expect(restored.delayMs, step.delayMs);
    expect(restored.payload['removedPositions'], [1, 2, 3]);
  });

  test('GameReplayRecord JSON round-trip', () {
    const record = GameReplayRecord(
      gameId: 'giftfall',
      roundId: 'giftfall-1',
      serverSeedHash: 'abc',
      clientSeed: 'client',
      nonce: 4,
      bet: 10,
      winAmount: 25,
      multiplier: 2.5,
      proofHash: 'proof',
      steps: [
        ReplayStepEvent(type: 'initial_grid', delayMs: 420, payload: {
          'grid': [
            ['a', 'b']
          ]
        }),
      ],
    );
    final restored = GameReplayRecord.fromJson(record.toJson());
    expect(restored.gameId, 'giftfall');
    expect(restored.roundId, record.roundId);
    expect(restored.multiplier, 2.5);
    expect(restored.isLegendary, isFalse);
    expect(restored.steps, hasLength(1));
    expect(restored.steps.first.type, 'initial_grid');
    expect(record.toPrettyJson(), contains('"gameId": "giftfall"'));
  });

  test('GameUiConfig JSON round-trip', () {
    const ui = GameUiConfig(displayRtpPercent: 95.2, showTurbo: false);
    final restored = GameUiConfig.fromJson(ui.toJson());
    expect(restored.displayRtpPercent, 95.2);
    expect(restored.showTurbo, isFalse);
    expect(restored.title, 'GIFTFALL');
  });
}
