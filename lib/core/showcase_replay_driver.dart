import 'package:flutter/widgets.dart';
import 'package:terna/core/game_replay_player.dart';

/// Replay driver that can also paint a Daily Big Wins stage.
abstract class ShowcaseReplayDriver extends ChangeNotifier
    implements GameReplayDriver {
  Widget buildStage();

  bool _stopped = false;

  bool get isStopped => _stopped;

  void beginPlayback() {
    _stopped = false;
  }

  @override
  void stop() {
    _stopped = true;
  }

  Future<void> waitMs(int ms) async {
    const slice = 40;
    var left = ms;
    while (left > 0 && !_stopped) {
      final step = left < slice ? left : slice;
      await Future<void>.delayed(Duration(milliseconds: step));
      left -= step;
    }
  }
}
