import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/features/sumo_escape/view_models/sumo_escape_view_model.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/models/sumo_escape/sumo_escape_models.dart';
import 'package:terna/providers/inventory/user_inventory.dart';
import 'package:terna/widgets/sumo_escape/sumo_escape_arena_widget.dart';

class SumoEscapeScreen extends ConsumerStatefulWidget {
  const SumoEscapeScreen({super.key});

  @override
  ConsumerState<SumoEscapeScreen> createState() => _SumoEscapeScreenState();
}

class _SumoEscapeScreenState extends ConsumerState<SumoEscapeScreen>
    with SingleTickerProviderStateMixin {
  SumoEscapeViewModel? _vm;
  bool _ready = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
    _pulse.addListener(_onPulse);
  }

  void _onPulse() {
    _vm?.syncClock();
  }

  @override
  void dispose() {
    _pulse.removeListener(_onPulse);
    _pulse.dispose();
    _vm?.dispose();
    super.dispose();
  }

  void _ensureVm() {
    if (_ready) return;
    _vm = SumoEscapeViewModel(
      readInventory: () =>
          ref.read(userInventoryProvider).value ?? const UserInventory(),
      applyBalanceDelta: ({int starsDelta = 0, double gramDelta = 0}) async {
        final current =
            ref.read(userInventoryProvider).value ?? const UserInventory();
        final notifier = ref.read(userInventoryProvider.notifier);
        if (starsDelta != 0) {
          const maxStars = 1125899906842624;
          final nextStars =
              (current.starsBalance + starsDelta).clamp(0, maxStars).toInt();
          await notifier.updateBalances(starsBalance: math.max(0, nextStars));
        }
        if (gramDelta != 0) {
          final nextGram = double.parse(
            math.max(0.0, current.gramBalance + gramDelta).toStringAsFixed(4),
          );
          await notifier.updateBalances(gramBalance: nextGram);
        }
      },
    );
    _ready = true;
  }

  @override
  Widget build(BuildContext context) {
    final inventoryState = ref.watch(userInventoryProvider);
    if (!inventoryState.hasValue) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    _ensureVm();
    final vm = _vm!;
    final inv = inventoryState.requireValue;

    return AnimatedBuilder(
      animation: Listenable.merge([vm, _pulse]),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF090A10),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    _Header(
                      vm: vm,
                      stars: inv.starsBalance,
                      gram: inv.gramBalance,
                      onAdmin: () => _openAdmin(vm),
                      onProof: () => _openProof(vm),
                    ),
                    _ModeTabs(vm: vm),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: SumoEscapeArenaWidget(
                            config: vm.config,
                            entries: vm.entries,
                            balls: vm.balls,
                            gate: vm.gate,
                            phase: vm.phase,
                            pulse: _pulse.value,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      vm.statusText,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pot  ${vm.potStars} ⭐   ${vm.potGram.toStringAsFixed(2)} GRAM    fighters ${vm.entries.length}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    if (vm.entries.isNotEmpty) _FighterRoster(entries: vm.entries),
                    _BetBar(vm: vm),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openAdmin(SumoEscapeViewModel vm) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF11151C),
      builder: (context) => _AdminSheet(vm: vm),
    );
  }

  void _openProof(SumoEscapeViewModel vm) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF11151C),
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  const Text(
                    'Round proofs',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: vm.exportProofJson()),
                      );
                    },
                    child: const Text('Export JSON'),
                  ),
                ],
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: vm.history.length,
                  itemBuilder: (context, i) {
                    final proof = vm.history[i];
                    return ListTile(
                      dense: true,
                      title: Text(
                        '${proof.roundId}  winner ${proof.winnerId ?? '-'}',
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        proof.proofHash,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.copy, color: Colors.white54),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(
                              text: vm.exportProofJson(proof: proof),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final SumoEscapeViewModel vm;
  final int stars;
  final double gram;
  final VoidCallback onAdmin;
  final VoidCallback onProof;

  const _Header({
    required this.vm,
    required this.stars,
    required this.gram,
    required this.onAdmin,
    required this.onProof,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 18),
          ),
          Expanded(
            child: Text(
              vm.uiConfig.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(vm.uiConfig.primaryColorHex),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Text(
            '⭐ $stars  💎 ${gram.toStringAsFixed(2)}',
            style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 11),
          ),
          IconButton(
            onPressed: onProof,
            icon: const Icon(Icons.history, color: Colors.white70),
          ),
          IconButton(
            onPressed: onAdmin,
            icon: const Icon(Icons.tune, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _ModeTabs extends StatelessWidget {
  final SumoEscapeViewModel vm;
  const _ModeTabs({required this.vm});

  @override
  Widget build(BuildContext context) {
    Widget tab(SumoMode mode, String label) {
      final selected = vm.mode == mode;
      return Expanded(
        child: GestureDetector(
          onTap: () => vm.setMode(mode),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF1F2937) : const Color(0xFF111827),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? const Color(0xFFF97316) : const Color(0xFF1F2937),
              ),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white54,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          tab(SumoMode.stars, 'Stars'),
          tab(SumoMode.gram, 'Gram'),
          tab(SumoMode.mixed, 'Stars&Gram'),
        ],
      ),
    );
  }
}

class _FighterRoster extends StatelessWidget {
  final List<SumoEntry> entries;
  const _FighterRoster({required this.entries});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        scrollDirection: Axis.horizontal,
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final entry = entries[i];
          final color = Color(entry.colorValue);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: color,
                  backgroundImage: entry.avatarAssetPath.isNotEmpty
                      ? AssetImage(entry.avatarAssetPath)
                      : null,
                  child: entry.avatarAssetPath.isEmpty
                      ? Text(
                          entry.isHouseKeeper
                              ? 'HK'
                              : (entry.name.isNotEmpty ? entry.name[0] : '?'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 6),
                Text(
                  entry.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BetBar extends StatelessWidget {
  final SumoEscapeViewModel vm;
  const _BetBar({required this.vm});

  @override
  Widget build(BuildContext context) {
    final waiting = vm.phase == SumoPhase.waiting;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          if (vm.mode != SumoMode.gram)
            _Stepper(
              label: '${vm.starsBet} ⭐',
              onMinus: waiting && !vm.localJoined ? () => vm.bumpStars(-5) : null,
              onPlus: waiting && !vm.localJoined ? () => vm.bumpStars(5) : null,
            ),
          if (vm.mode != SumoMode.stars)
            _Stepper(
              label: vm.gramBet.toStringAsFixed(2),
              onMinus: waiting && !vm.localJoined ? () => vm.bumpGram(-0.1) : null,
              onPlus: waiting && !vm.localJoined ? () => vm.bumpGram(0.1) : null,
            ),
          const Spacer(),
          if (vm.phase == SumoPhase.finished || vm.phase == SumoPhase.cancelled)
            ElevatedButton(
              onPressed: vm.playAgain,
              child: const Text('Again'),
            )
          else
            ElevatedButton(
              onPressed:
                  waiting && vm.ready && !vm.localJoined ? vm.joinLocal : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                foregroundColor: Colors.black,
              ),
              child: Text(vm.localJoined ? 'Joined' : 'Join'),
            ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final String label;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  const _Stepper({required this.label, this.onMinus, this.onPlus});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(onPressed: onMinus, icon: const Icon(Icons.remove, color: Colors.white)),
        Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        IconButton(onPressed: onPlus, icon: const Icon(Icons.add, color: Colors.white)),
      ],
    );
  }
}

class _AdminSheet extends StatefulWidget {
  final SumoEscapeViewModel vm;
  const _AdminSheet({required this.vm});

  @override
  State<_AdminSheet> createState() => _AdminSheetState();
}

class _AdminSheetState extends State<_AdminSheet> {
  late SumoAdminConfig cfg;
  String stress = '';

  @override
  void initState() {
    super.initState();
    cfg = widget.vm.config;
  }

  @override
  Widget build(BuildContext context) {
    Widget numField(String label, double value, ValueChanged<double> onChanged) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextFormField(
          initialValue: value.toString(),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(color: Colors.white54),
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) {
            final parsed = double.tryParse(v);
            if (parsed != null) onChanged(parsed);
          },
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Admin / Tuning',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
            ),
            numField('starsUsdRate', cfg.starsUsdRate,
                (v) => cfg = cfg.copyWith(starsUsdRate: v)),
            numField('starsDiscountOffset', cfg.starsDiscountOffset,
                (v) => cfg = cfg.copyWith(starsDiscountOffset: v)),
            TextFormField(
              initialValue: cfg.tonGramEndpoint,
              style: const TextStyle(color: Colors.white, fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'tonGramEndpoint',
                labelStyle: TextStyle(color: Colors.white54),
              ),
              onChanged: (v) => cfg = cfg.copyWith(tonGramEndpoint: v),
            ),
            numField('gramUsdFallback', cfg.gramUsdFallback,
                (v) => cfg = cfg.copyWith(gramUsdFallback: v)),
            numField('houseRakePercent', cfg.houseRakePercent,
                (v) => cfg = cfg.copyWith(houseRakePercent: v)),
            numField('gateIntervalMinSec', cfg.gateIntervalMinSec,
                (v) => cfg = cfg.copyWith(gateIntervalMinSec: v)),
            numField('gateIntervalMaxSec', cfg.gateIntervalMaxSec,
                (v) => cfg = cfg.copyWith(gateIntervalMaxSec: v)),
            numField('gateAlertMinSec', cfg.gateAlertMinSec,
                (v) => cfg = cfg.copyWith(gateAlertMinSec: v)),
            numField('gateAlertMaxSec', cfg.gateAlertMaxSec,
                (v) => cfg = cfg.copyWith(gateAlertMaxSec: v)),
            numField('endgameWidenMin', cfg.endgameWidenMin,
                (v) => cfg = cfg.copyWith(endgameWidenMin: v)),
            numField('endgameWidenMax', cfg.endgameWidenMax,
                (v) => cfg = cfg.copyWith(endgameWidenMax: v)),
            numField('bounciness', cfg.bounciness,
                (v) => cfg = cfg.copyWith(bounciness: v)),
            numField('launchImpulse', cfg.launchImpulse,
                (v) => cfg = cfg.copyWith(launchImpulse: v)),
            numField('minSpeedFloor', cfg.minSpeedFloor,
                (v) => cfg = cfg.copyWith(minSpeedFloor: v)),
            numField('antiStallImpulse', cfg.antiStallImpulse,
                (v) => cfg = cfg.copyWith(antiStallImpulse: v)),
            numField('minRadiusPx', cfg.minRadiusPx,
                (v) => cfg = cfg.copyWith(minRadiusPx: v)),
            numField('maxRadiusPx', cfg.maxRadiusPx,
                (v) => cfg = cfg.copyWith(maxRadiusPx: v)),
            numField('waitCancelSec', cfg.waitCancelSec.toDouble(),
                (v) => cfg = cfg.copyWith(waitCancelSec: v.round())),
            SwitchListTile(
              value: cfg.houseKeeperEnabled,
              onChanged: (v) => setState(() {
                cfg = cfg.copyWith(houseKeeperEnabled: v);
              }),
              title: const Text('House Keeper', style: TextStyle(color: Colors.white)),
            ),
            SwitchListTile(
              value: cfg.devNpcHarnessEnabled,
              onChanged: (v) => setState(() {
                cfg = cfg.copyWith(devNpcHarnessEnabled: v);
              }),
              title: const Text('Dev NPC harness', style: TextStyle(color: Colors.white)),
            ),
            numField('npcHarnessCount', cfg.npcHarnessCount.toDouble(),
                (v) => cfg = cfg.copyWith(npcHarnessCount: v.round().clamp(2, 200))),
            const SizedBox(height: 8),
            Text(
              'Live rates: star ${widget.vm.rates.starRate.toStringAsFixed(4)}  gram ${widget.vm.rates.gramRate.toStringAsFixed(4)} (${widget.vm.rates.gramSource})',
              style: const TextStyle(color: Color(0xFF86EFAC), fontSize: 12),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton(
                  onPressed: () async {
                    await widget.vm.saveConfig(cfg);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () async {
                    final n = await widget.vm.runNpcStress();
                    setState(() => stress = 'Stress rounds completed: $n');
                  },
                  child: const Text('Run 200-NPC stress'),
                ),
              ],
            ),
            if (stress.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(stress, style: const TextStyle(color: Colors.white70)),
              ),
          ],
        ),
      ),
    );
  }
}
