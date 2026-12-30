import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/features/giftfall/view_models/giftfall_view_model.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/providers/inventory/user_inventory.dart';
import 'package:terna/widgets/giftfall/giftfall_grid_widget.dart';

class GiftfallGameScreen extends ConsumerStatefulWidget {
  const GiftfallGameScreen({super.key});

  @override
  ConsumerState<GiftfallGameScreen> createState() => _GiftfallGameScreenState();
}

class _GiftfallGameScreenState extends ConsumerState<GiftfallGameScreen> {
  GiftfallViewModel? _viewModel;
  bool _ready = false;

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  void _ensureVm() {
    if (_ready) return;
    final inv = ref.read(userInventoryProvider).requireValue;
    _viewModel = GiftfallViewModel(
      inventory: inv,
      readInventory: () =>
          ref.read(userInventoryProvider).value ?? const UserInventory(),
      applyBalanceDelta: ({int starsDelta = 0, double gramDelta = 0}) async {
        final current =
            ref.read(userInventoryProvider).value ?? const UserInventory();
        final notifier = ref.read(userInventoryProvider.notifier);
        if (starsDelta != 0) {
          const maxStars = 1125899906842624; // 1 << 50, web-safe
          final nextStars = (current.starsBalance + starsDelta)
              .clamp(0, maxStars)
              .toInt();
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
    final vm = _viewModel!;
    final liveInventory = inventoryState.requireValue;
    if (!vm.isBusy) {
      vm.syncInventory(liveInventory);
    }

    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        if (vm.isLoading) {
          return const Scaffold(
            backgroundColor: Colors.black,
            body: Center(child: CircularProgressIndicator(color: Color(0xFF22C55E))),
          );
        }
        if (vm.loadError != null || vm.config == null || vm.displayGrid == null) {
          return Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: Text(
                vm.loadError ?? 'Failed to load Giftfall',
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    _TopBar(vm: vm, onHistory: () => _openHistory(vm), onInfo: () => _openInfo(vm)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                      child: Row(
                        children: [
                          _BalanceChip(
                            label: vm.currency == Currency.stars
                                ? '★ ${liveInventory.starsBalance}'
                                : '💎 ${liveInventory.gramBalance.toStringAsFixed(2)}',
                            onTap: vm.isBusy
                                ? null
                                : () => vm.setCurrency(
                                      vm.currency == Currency.stars
                                          ? Currency.gram
                                          : Currency.stars,
                                    ),
                          ),
                          const Spacer(),
                          _WinChip(
                            value: vm.currency == Currency.stars
                                ? '${vm.displayedWin.round()}'
                                : vm.displayedWin.toStringAsFixed(2),
                            stars: vm.currency == Currency.stars,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                        child: Column(
                          children: [
                            GiftfallGridWidget(
                              config: vm.config!,
                              grid: vm.displayGrid!,
                              previousGrid: vm.previousGrid,
                              cue: vm.cue,
                              animToken: vm.animToken,
                              duration: vm.animDuration,
                              highlighted: vm.highlighted,
                              exploding: vm.exploding,
                              removedForCollapse: vm.removedForCollapse,
                              popups: vm.popups,
                              scatterPulse: vm.scatterPulse,
                              scatterCount: vm.scatterCount,
                              multiplierFly: vm.multiplierFly,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              vm.inFreeSpins
                                  ? 'FREE SPINS  •  ${vm.freeSpinsRemaining} left'
                                  : vm.statusText,
                              style: TextStyle(
                                color: vm.inFreeSpins
                                    ? const Color(0xFF86EFAC)
                                    : const Color(0xFF94A3B8),
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _Controls(vm: vm),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openHistory(GiftfallViewModel vm) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF11151C),
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          builder: (context, controller) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text(
                        'History / Proofs',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: vm.exportProofJson()),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Session proof JSON copied')),
                            );
                          }
                        },
                        child: const Text('Export JSON'),
                      ),
                    ],
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: controller,
                      itemCount: vm.history.length,
                      itemBuilder: (context, i) {
                        final round = vm.history[i];
                        return ListTile(
                          dense: true,
                          title: Text(
                            '#${round.nonce}  ${round.mode}  x${round.totalMultiplier.toStringAsFixed(2)}',
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            'bet ${round.chargedAmount}  win ${round.winAmount}',
                            style: const TextStyle(color: Colors.white54),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.copy, color: Colors.white54, size: 18),
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: vm.exportProofJson(single: round)),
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
      },
    );
  }

  void _openInfo(GiftfallViewModel vm) {
    final seedController = TextEditingController(text: vm.clientSeed);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF11151C),
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (context, setModal) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Giftfall info',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '6x5 scatter-pays. 8+ matching gifts anywhere pay. Winners tumble until no new match. 4+ Electric Skulls start free spins. Swag Bag multipliers apply in free spins. Payouts use the base bet.',
                      style: TextStyle(color: Colors.white70, height: 1.35),
                    ),
                    const SizedBox(height: 12),
                    Text('Server seed hash: ${vm.serverSeedHash}',
                        style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: seedController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Client seed',
                        labelStyle: TextStyle(color: Colors.white54),
                      ),
                      onSubmitted: vm.setClientSeed,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: GiftfallVolatility.values.map((v) {
                        final selected = vm.volatility == v;
                        return ChoiceChip(
                          label: Text(v.name),
                          selected: selected,
                          onSelected: vm.isBusy
                              ? null
                              : (_) {
                                  vm.setVolatility(v);
                                  setModal(() {});
                                },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Spins ${vm.session.totalSpins}   wagered ${vm.session.totalWagered.toStringAsFixed(2)}   won ${vm.session.totalWon.toStringAsFixed(2)}   RTP ${(vm.session.actualRtp * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(color: Color(0xFF86EFAC), fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: vm.isBusy
                          ? null
                          : () {
                              vm.rotateServerSeed();
                              setModal(() {});
                            },
                      child: const Text('Rotate server seed'),
                    ),
                    if (vm.revealedServerSeed != null)
                      Text(
                        'Previous server seed: ${vm.revealedServerSeed}',
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    const SizedBox(height: 8),
                    ...vm.config!.symbols.map((s) {
                      final pay = s.pay.pays.entries
                          .map((e) => '${e.key}+: ${e.value}x')
                          .join('  ');
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Image.asset(s.assetPath, width: 28, height: 28),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${s.name}  ${s.kind.name}  $pay',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  final GiftfallViewModel vm;
  final VoidCallback onHistory;
  final VoidCallback onInfo;

  const _TopBar({
    required this.vm,
    required this.onHistory,
    required this.onInfo,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          ),
          const Spacer(),
          const Text(
            'GIFTFALL',
            style: TextStyle(
              color: Color(0xFF4ADE80),
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
              fontSize: 18,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: vm.cycleSpeed,
            child: Text(
              vm.speed.label,
              style: const TextStyle(
                color: Color(0xFF86EFAC),
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          IconButton(
            onPressed: onHistory,
            icon: const Icon(Icons.history_rounded, color: Colors.white70),
          ),
          IconButton(
            onPressed: onInfo,
            icon: const Icon(Icons.info_outline_rounded, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _BalanceChip extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _BalanceChip({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1F29),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFFFBBF24),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _WinChip extends StatelessWidget {
  final String value;
  final bool stars;
  const _WinChip({required this.value, required this.stars});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F29),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Text('WIN', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(width: 4),
          Text(stars ? '★' : '💎', style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  final GiftfallViewModel vm;
  const _Controls({required this.vm});

  @override
  Widget build(BuildContext context) {
    final boostCost = vm.chargedBet;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: vm.isBusy ? null : vm.toggleBonusBoost,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1F29),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: vm.bonusBoost ? const Color(0xFF4ADE80) : const Color(0xFF2A3140),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          vm.bonusBoost ? Icons.toggle_on : Icons.toggle_off,
                          color: vm.bonusBoost ? const Color(0xFF4ADE80) : Colors.white38,
                        ),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Bonus boost\nbet +25%',
                            style: TextStyle(color: Colors.white, fontSize: 11, height: 1.2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: vm.isBusy ? null : () => vm.spin(buyBonus: true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3F2E0A),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFBBF24)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Buy bonus',
                          style: TextStyle(
                            color: Color(0xFFFBBF24),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          vm.currency == Currency.stars
                              ? '${vm.buyBonusCost.round()} ★'
                              : vm.buyBonusCost.toStringAsFixed(2),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1F29),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: vm.isBusy ? null : () => vm.changeBet(-1),
                        icon: const Icon(Icons.remove, color: Colors.white),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            const Text('Bet', style: TextStyle(color: Colors.white54, fontSize: 11)),
                            Text(
                              vm.currency == Currency.stars
                                  ? '${vm.baseBet.round()} ★'
                                  : vm.baseBet.toStringAsFixed(2),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (vm.bonusBoost)
                              Text(
                                'cost ${vm.currency == Currency.stars ? boostCost.round() : boostCost.toStringAsFixed(2)}',
                                style: const TextStyle(color: Color(0xFF86EFAC), fontSize: 10),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: vm.isBusy ? null : () => vm.changeBet(1),
                        icon: const Icon(Icons.add, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: vm.isBusy
                    ? (vm.autoSpin ? vm.stopAuto : null)
                    : () => vm.startAuto(25),
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1F29),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    vm.autoSpin ? 'Stop' : 'Auto',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: vm.isBusy ? null : () => vm.spin(),
                child: Container(
                  width: 74,
                  height: 74,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFF4ADE80), Color(0xFF16A34A)],
                    ),
                  ),
                  child: const Icon(Icons.sync_rounded, color: Colors.black, size: 34),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
