import 'package:flutter/material.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/game_replay_player.dart';
import 'package:terna/core/showcase_replay_driver.dart';
import 'package:terna/features/ball_escape/ball_escape_replay_runner.dart';
import 'package:terna/features/cases/cases_replay_runner.dart';
import 'package:terna/features/giftfall/giftfall_replay_runner.dart';
import 'package:terna/features/mines/mines_replay_runner.dart';
import 'package:terna/features/sumo_escape/sumo_replay_runner.dart';
import 'package:terna/features/territory_game/territory_replay_runner.dart';
import 'package:terna/features/tower_game/tower_replay_runner.dart';
import 'package:terna/features/upgrade_game/upgrade_replay_runner.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';
import 'package:terna/services/core/daily_big_wins_store.dart';
import 'package:terna/services/giftfall/giftfall_config_loader.dart';
import 'package:terna/widgets/giftfall/giftfall_grid_widget.dart';

class DailyBigWinsScreen extends StatefulWidget {
  const DailyBigWinsScreen({super.key});

  @override
  State<DailyBigWinsScreen> createState() => _DailyBigWinsScreenState();
}

class _DailyBigWinsScreenState extends State<DailyBigWinsScreen> {
  final DailyBigWinsStore _store = DailyBigWinsStore();

  bool _loading = true;
  String? _error;
  List<GameReplayRecord> _records = [];
  GiftfallConfig? _giftfallConfig;
  GiftfallReplayRunner? _giftfallRunner;
  final Map<String, ShowcaseReplayDriver> _drivers = {};
  GameReplayOrchestrator? _orchestrator;
  GameReplayRecord? _current;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      final loaded = await GiftfallConfigLoader.loadBundle();
      final records = await _store.loadToday();
      if (!mounted) return;
      setState(() {
        _giftfallConfig = loaded.config;
        _records = records;
        _loading = false;
      });
      if (records.isNotEmpty) {
        _startLoop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _startLoop() {
    final config = _giftfallConfig;
    if (config == null) return;
    final giftfall = GiftfallReplayRunner(config: config, baseBet: 1);
    giftfall.addListener(_onRunnerTick);
    giftfall.surface.addListener(_onRunnerTick);
    _giftfallRunner = giftfall;

    _drivers
      ..clear()
      ..addAll({
        'ball_escape': BallEscapeReplayRunner(),
        'sumo_escape': SumoReplayRunner(),
        'mines': MinesReplayRunner(),
        'upgrade': UpgradeReplayRunner(),
        'tower': TowerReplayRunner(),
        'territory': TerritoryReplayRunner(),
        'cases': CasesReplayRunner(),
      });
    for (final driver in _drivers.values) {
      driver.addListener(_onRunnerTick);
    }

    final orchestrator = GameReplayOrchestrator(
      drivers: {
        'giftfall': giftfall,
        ..._drivers,
      },
      onRecordStart: (record) {
        if (!mounted) return;
        setState(() => _current = record);
      },
    );
    _orchestrator = orchestrator;
    orchestrator.playAll(_records, loop: true);
  }

  void _onRunnerTick() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _orchestrator?.stop();
    _giftfallRunner?.removeListener(_onRunnerTick);
    _giftfallRunner?.surface.removeListener(_onRunnerTick);
    _giftfallRunner?.dispose();
    for (final driver in _drivers.values) {
      driver.removeListener(_onRunnerTick);
      driver.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                _header(),
                Expanded(child: _body()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 12, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 18),
          ),
          const Spacer(),
          const Text(
            'DAILY BIG WINS',
            style: TextStyle(
              color: Color(0xFFFBBF24),
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
              fontSize: 16,
            ),
          ),
          const Spacer(),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFFBBF24)),
      );
    }
    if (_error != null) {
      return Center(
        child: Text(_error!, style: const TextStyle(color: Colors.white70)),
      );
    }
    if (_records.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Start playing first',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 22,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Play a supported game and land a 1x or bigger win to fill today\'s showcase.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, height: 1.35),
            ),
          ],
        ),
      );
    }

    final current = _current;
    return Column(
      children: [
        if (current != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF12161E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2A3140)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${current.gameId.toUpperCase()}   x${current.multiplier.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Color(0xFFFBBF24),
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'bet ${current.bet}   win ${current.winAmount}   #${current.nonce}',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        Expanded(child: _stage(current)),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _stage(GameReplayRecord? current) {
    if (current == null) {
      return const Center(
        child: Text('Preparing replay...',
            style: TextStyle(color: Colors.white54)),
      );
    }
    if (current.gameId == 'giftfall') {
      final runner = _giftfallRunner;
      final config = _giftfallConfig;
      final surface = runner?.surface;
      if (config == null || surface?.displayGrid == null) {
        return const Center(
          child:
              Text('Preparing replay...', style: TextStyle(color: Colors.white54)),
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Center(
          child: GiftfallGridWidget(
            config: config,
            grid: surface!.displayGrid!,
            previousGrid: surface.previousGrid,
            cue: surface.cue,
            animToken: surface.animToken,
            duration: surface.animDuration,
            highlighted: surface.highlighted,
            exploding: surface.exploding,
            removedForCollapse: surface.removedForCollapse,
            popups: surface.popups,
            scatterPulse: surface.scatterPulse,
            scatterCount: surface.scatterCount,
            multiplierFly: surface.multiplierFly,
            activeMultiplierSum: surface.activeMultiplierSum,
            inFreeSpins: surface.inFreeSpins,
            bannerText: surface.bannerText,
          ),
        ),
      );
    }
    final driver = _drivers[current.gameId];
    if (driver == null) {
      return Center(
        child: Text(
          'Replay for ${current.gameId} is not available yet.',
          style: const TextStyle(color: Colors.white54),
        ),
      );
    }
    return driver.buildStage();
  }
}
