import 'package:flutter/foundation.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/game_replay_player.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';

/// Display surface used by live play and by standalone showcase playback.
class GiftfallReplaySurface extends ChangeNotifier {
  GiftfallReplaySurface({required this.config});

  final GiftfallConfig config;

  GiftfallGrid? displayGrid;
  GiftfallGrid? previousGrid;
  Set<int> highlighted = {};
  Set<int> exploding = {};
  Set<int> removedForCollapse = {};
  List<GiftfallWinPopup> popups = [];
  GiftfallAnimCue cue = GiftfallAnimCue.idle;
  int animToken = 0;
  Duration animDuration = const Duration(milliseconds: 1);
  bool scatterPulse = false;
  bool multiplierFly = false;
  int scatterCount = 0;
  bool inFreeSpins = false;
  int freeSpinsRemaining = 0;
  int freeSpinsTotal = 0;
  int freeSpinCurrent = 0;
  int activeMultiplierSum = 0;
  String? bannerText;
  String statusText = '';
  double displayedWin = 0;

  void refresh() => notifyListeners();
}

/// Plays a Giftfall [GameReplayRecord] with the same tumble / free-spin cues as live play.
class GiftfallReplayRunner extends ChangeNotifier implements GameReplayDriver {
  GiftfallReplayRunner({
    required this.config,
    this.baseBet = 1,
    GiftfallReplaySurface? surface,
  }) : surface = surface ?? GiftfallReplaySurface(config: config);

  final GiftfallConfig config;
  final double baseBet;
  final GiftfallReplaySurface surface;

  bool _stopped = false;
  bool isPlaying = false;

  @override
  String get gameId => 'giftfall';

  @override
  void stop() {
    _stopped = true;
  }

  @override
  Future<void> play(GameReplayRecord record) async {
    _stopped = false;
    isPlaying = true;
    surface.inFreeSpins = false;
    surface.bannerText = null;
    surface.displayedWin = 0;
    surface.statusText = 'Replaying #${record.nonce}';
    surface.refresh();
    notifyListeners();

    for (final step in record.steps) {
      if (_stopped) break;
      await _playStep(step, record);
    }

    surface.highlighted = {};
    surface.exploding = {};
    surface.popups = [];
    surface.bannerText = null;
    surface.inFreeSpins = false;
    surface.cue = GiftfallAnimCue.idle;
    surface.statusText = _stopped ? 'Replay stopped' : 'Replay finished';
    surface.refresh();
    isPlaying = false;
    notifyListeners();
  }

  Future<void> _playStep(ReplayStepEvent step, GameReplayRecord record) async {
    switch (step.type) {
      case 'initial_grid':
        await _playInitialGrid(step);
        break;
      case 'tumble':
        await _playTumble(step);
        break;
      case 'free_spin':
        await _playFreeSpin(step);
        break;
      default:
        await _wait(step.delayMs);
    }
  }

  Future<void> _playInitialGrid(ReplayStepEvent step) async {
    final grid = _gridFromPayload(step.payload);
    surface.previousGrid = surface.displayGrid;
    surface.highlighted = {};
    surface.exploding = {};
    surface.popups = [];
    surface.scatterPulse = false;
    surface.multiplierFly = false;
    await _playCue(GiftfallAnimCue.dropOut, 280);
    if (_stopped) return;
    surface.displayGrid = grid;
    surface.scatterCount = _countScatters(grid);
    surface.previousGrid = null;
    await _playCue(GiftfallAnimCue.dropIn, step.delayMs);
    if (surface.scatterCount >= 1) {
      surface.scatterPulse = surface.scatterCount >= 3;
      await _playCue(
        GiftfallAnimCue.scatterPulse,
        surface.scatterCount >= 3 ? 400 : 220,
      );
      surface.scatterPulse = surface.scatterCount >= 3;
    }
  }

  Future<void> _playTumble(ReplayStepEvent step) async {
    final tumble = GiftfallTumbleStep.fromJson(
      step.payload,
      cols: config.cols,
      rows: config.rows,
    );
    surface.displayGrid = tumble.gridBefore;
    surface.highlighted = tumble.removedPositions.toSet();
    surface.exploding = {};
    surface.popups = _popupsFor(tumble);
    await _playCue(GiftfallAnimCue.highlight, 320);
    if (_stopped) return;

    surface.exploding = tumble.removedPositions.toSet();
    await _playCue(GiftfallAnimCue.explode, 240);
    if (_stopped) return;

    if (!surface.inFreeSpins) {
      surface.displayedWin += tumble.stepPayoutMultiplier * baseBet;
    }
    surface.previousGrid = tumble.gridBefore;
    surface.displayGrid = tumble.gridAfter;
    surface.removedForCollapse = tumble.removedPositions.toSet();
    surface.highlighted = {};
    surface.exploding = {};
    surface.scatterCount = _countScatters(tumble.gridAfter);
    await _playCue(GiftfallAnimCue.collapse, 500);
    surface.popups = [];
    await _wait(160);
  }

  Future<void> _playFreeSpin(ReplayStepEvent step) async {
    final index = (step.payload['index'] as num?)?.toInt() ?? 1;
    final total = (step.payload['total'] as num?)?.toInt() ?? 1;
    surface.inFreeSpins = true;
    surface.freeSpinCurrent = index;
    surface.freeSpinsTotal = total;
    surface.freeSpinsRemaining = (total - index + 1).clamp(0, 999);
    surface.bannerText = 'REPLAY FREE SPIN $index/$total';
    surface.statusText = 'Free Spin $index / $total';
    surface.refresh();
    notifyListeners();
    await _wait(280);
    if (_stopped) return;
    surface.bannerText = null;

    final spinRaw = step.payload['spin'];
    if (spinRaw is! Map) {
      await _wait(step.delayMs);
      return;
    }
    final spin = GiftfallSpinResult.fromJson(
      Map<String, dynamic>.from(spinRaw),
      cols: config.cols,
      rows: config.rows,
    );
    await _animateSpin(spin, freeSpin: true);

    if (spin.freeSpinsRetriggered > 0) {
      surface.freeSpinsTotal += spin.freeSpinsRetriggered;
      surface.freeSpinsRemaining += spin.freeSpinsRetriggered;
      surface.bannerText = '+${spin.freeSpinsRetriggered} FREE SPINS!';
      surface.refresh();
      notifyListeners();
      await _wait(650);
      surface.bannerText = null;
    }
  }

  Future<void> _animateSpin(
    GiftfallSpinResult spin, {
    required bool freeSpin,
  }) async {
    surface.previousGrid = surface.displayGrid;
    surface.highlighted = {};
    surface.exploding = {};
    surface.popups = [];
    surface.scatterPulse = false;
    surface.multiplierFly = false;

    await _playCue(GiftfallAnimCue.dropOut, 380);
    if (_stopped) return;

    surface.displayGrid = spin.initialGrid;
    surface.scatterCount = spin.scatterCount;
    surface.previousGrid = null;
    await _playCue(GiftfallAnimCue.dropIn, 640);

    if (surface.scatterCount >= 1) {
      surface.scatterPulse = surface.scatterCount >= 3;
      await _playCue(
        GiftfallAnimCue.scatterPulse,
        surface.scatterCount >= 3 ? 400 : 220,
      );
      surface.scatterPulse = surface.scatterCount >= 3;
    }

    for (final tumble in spin.tumbleSteps) {
      if (_stopped) return;
      await _playTumble(
        ReplayStepEvent(
          type: 'tumble',
          delayMs: 520,
          payload: tumble.toReplayJson(),
        ),
      );
    }

    surface.displayGrid = spin.finalGrid;
    surface.scatterCount = spin.scatterCount;
    if (freeSpin && spin.multiplierSum > 0 && spin.tumblePayMultiplier > 0) {
      surface.activeMultiplierSum = spin.multiplierSum;
      surface.multiplierFly = true;
      await _playCue(GiftfallAnimCue.multiplierFly, 520);
      surface.multiplierFly = false;
    }

    surface.displayedWin += spin.totalMultiplier * baseBet;
    surface.cue = GiftfallAnimCue.idle;
    surface.refresh();
    notifyListeners();
  }

  GiftfallGrid _gridFromPayload(Map<String, dynamic> payload) {
    final cells = payload['cells'] as List?;
    if (cells != null) {
      return GiftfallGrid(
        cols: config.cols,
        rows: config.rows,
        cells: cells
            .map((e) => GiftfallCell.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
    }
    return GiftfallGrid.fromIdMatrix(
      (payload['grid'] as List?) ?? const [],
      cols: config.cols,
      rows: config.rows,
    );
  }

  List<GiftfallWinPopup> _popupsFor(GiftfallTumbleStep step) {
    return step.clusters.map((cluster) {
      var colSum = 0.0;
      var rowSum = 0.0;
      for (final index in cluster.positions) {
        colSum += index % config.cols;
        rowSum += index ~/ config.cols;
      }
      final n = cluster.positions.isEmpty ? 1 : cluster.positions.length;
      final amount = cluster.multiplier * baseBet;
      final def = config.symbolById(cluster.symbolId);
      final color = switch (def.tier) {
        'low' => ColorHint.cyan,
        'mid' => ColorHint.lime,
        'high' => ColorHint.gold,
        _ => ColorHint.pink,
      };
      return GiftfallWinPopup(
        text: '+${amount.toStringAsFixed(2)}',
        xFrac: ((colSum / n) + 0.5) / config.cols,
        yFrac: ((rowSum / n) + 0.5) / config.rows,
        color: color,
      );
    }).toList();
  }

  int _countScatters(GiftfallGrid grid) {
    var count = 0;
    for (final cell in grid.cells) {
      if (config.symbolById(cell.symbolId).kind == GiftfallSymbolKind.scatter) {
        count++;
      }
    }
    return count;
  }

  Future<void> _playCue(GiftfallAnimCue next, int ms) async {
    surface.cue = next;
    surface.animDuration = Duration(milliseconds: ms.clamp(40, 4000));
    surface.animToken++;
    surface.refresh();
    notifyListeners();
    await _wait(ms);
  }

  Future<void> _wait(int ms) async {
    const slice = 40;
    var left = ms;
    while (left > 0 && !_stopped) {
      final step = left < slice ? left : slice;
      await Future<void>.delayed(Duration(milliseconds: step));
      left -= step;
    }
  }

  @override
  void dispose() {
    stop();
    surface.dispose();
    super.dispose();
  }
}
