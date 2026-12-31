import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/game_ui_config.dart';
import 'package:terna/features/giftfall/view_models/giftfall_view_model.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/providers/inventory/user_inventory.dart';
import 'package:terna/services/giftfall/giftfall_audio_service.dart';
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
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF22C55E)),
            ),
          );
        }
        if (vm.loadError != null ||
            vm.config == null ||
            vm.displayGrid == null) {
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
                    _TopBar(
                      vm: vm,
                      uiConfig: vm.uiConfig,
                      onHistory: () => _openHistory(vm),
                      onInfo: () => _openInfo(vm),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                      child: Row(
                        children: [
                          _CurrencyBalanceSwitch(
                            currency: vm.currency,
                            stars: liveInventory.starsBalance,
                            gram: liveInventory.gramBalance,
                            enabled: !vm.isBusy,
                            onSelect: vm.setCurrency,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _WinChip(
                              label: vm.inFreeSpins ? 'BONUS WIN' : 'WIN',
                              value: vm.currency == Currency.stars
                                  ? '${vm.displayedWin.round()}'
                                  : vm.displayedWin.toStringAsFixed(2),
                              stars: vm.currency == Currency.stars,
                              highlighted: vm.displayedWin > 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _RoundStatusStrip(vm: vm),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Center(
                          child: ClipRect(
                            child: GiftfallGridWidget(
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
                              activeMultiplierSum: vm.activeMultiplierSum,
                              inFreeSpins: vm.inFreeSpins,
                              bannerText: vm.bannerText,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _Controls(vm: vm, uiConfig: vm.uiConfig),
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
                              const SnackBar(
                                  content: Text('Session proof JSON copied')),
                            );
                          }
                        },
                        child: const Text('Export JSON'),
                      ),
                    ],
                  ),
                  if (vm.uiConfig.showLiveReplays &&
                      vm.legendaryReplays.isNotEmpty) ...[
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Big wins',
                        style: TextStyle(
                          color: Color(0xFFFBBF24),
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 132,
                      child: ListView.builder(
                        itemCount: vm.legendaryReplays.length,
                        itemBuilder: (context, i) {
                          final record = vm.legendaryReplays[i];
                          return ListTile(
                            dense: true,
                            title: Text(
                              'x${record.multiplier.toStringAsFixed(2)}  win ${record.winAmount}',
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              '#${record.nonce}  bet ${record.bet}',
                              style: const TextStyle(color: Colors.white54),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: vm.isBusy
                                      ? null
                                      : () {
                                          Navigator.of(context).pop();
                                          vm.playReplay(record);
                                        },
                                  child: Text(vm.uiConfig.replayButtonLabel),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.copy,
                                      color: Colors.white54, size: 18),
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: record.toPrettyJson()),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(color: Color(0xFF2A3140)),
                  ],
                  Expanded(
                    child: ListView.builder(
                      controller: controller,
                      itemCount: vm.history.length,
                      itemBuilder: (context, i) {
                        final round = vm.history[i];
                        GameReplayRecord? matching;
                        for (final r in vm.legendaryReplays) {
                          if (r.roundId == round.roundId) {
                            matching = r;
                            break;
                          }
                        }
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
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (matching != null &&
                                  vm.uiConfig.showLiveReplays)
                                TextButton(
                                  onPressed: vm.isBusy
                                      ? null
                                      : () {
                                          Navigator.of(context).pop();
                                          vm.playReplay(matching!);
                                        },
                                  child: Text(vm.uiConfig.replayButtonLabel),
                                ),
                              IconButton(
                                icon: const Icon(Icons.copy,
                                    color: Colors.white54, size: 18),
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(
                                        text: vm.exportProofJson(single: round)),
                                  );
                                },
                              ),
                            ],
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
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 11)),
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
                      style: const TextStyle(
                          color: Color(0xFF86EFAC), fontSize: 12),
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
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 11),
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
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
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
  final GameUiConfig uiConfig;
  final VoidCallback onHistory;
  final VoidCallback onInfo;

  const _TopBar({
    required this.vm,
    required this.uiConfig,
    required this.onHistory,
    required this.onInfo,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 18),
          ),
          const Spacer(),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                uiConfig.title,
                style: TextStyle(
                  color: Color(uiConfig.primaryColorHex),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                  fontSize: 17,
                ),
              ),
              if (uiConfig.subtitle.isNotEmpty)
                Text(
                  uiConfig.subtitle,
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const Spacer(),
          if (uiConfig.showRtpBadge)
            Container(
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF14532D),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Color(uiConfig.primaryColorHex)),
              ),
              child: Text(
                'RTP ${uiConfig.displayRtpPercent.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: Color(uiConfig.primaryColorHex),
                  fontWeight: FontWeight.w800,
                  fontSize: 9,
                ),
              ),
            ),
          if (vm.isReplaying && vm.activeReplayLabel != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                vm.activeReplayLabel!,
                style: TextStyle(
                  color: Color(uiConfig.accentColorHex),
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Sound',
            onPressed: vm.toggleSound,
            icon: Icon(
              GiftfallAudioService.soundEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: GiftfallAudioService.soundEnabled
                  ? const Color(0xFF86EFAC)
                  : Colors.white38,
              size: 20,
            ),
          ),
          TextButton(
            onPressed: vm.cycleSpeed,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: const Size(0, 32),
            ),
            child: Text(
              vm.speed.label,
              style: const TextStyle(
                color: Color(0xFF86EFAC),
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
          IconButton(
            onPressed: onHistory,
            icon: const Icon(Icons.history_rounded,
                color: Colors.white70, size: 20),
          ),
          IconButton(
            onPressed: onInfo,
            icon: const Icon(Icons.info_outline_rounded,
                color: Colors.white70, size: 20),
          ),
        ],
      ),
    );
  }
}

class _CurrencyBalanceSwitch extends StatelessWidget {
  final Currency currency;
  final int stars;
  final double gram;
  final bool enabled;
  final ValueChanged<Currency> onSelect;

  const _CurrencyBalanceSwitch({
    required this.currency,
    required this.stars,
    required this.gram,
    required this.enabled,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFF141820),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2A3140)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pill(
            selected: currency == Currency.stars,
            text: '⭐ $stars',
            accent: const Color(0xFFFBBF24),
            onTap: enabled ? () => onSelect(Currency.stars) : null,
          ),
          const SizedBox(width: 4),
          _pill(
            selected: currency == Currency.gram,
            text: '💎 ${gram.toStringAsFixed(2)}',
            accent: const Color(0xFF38BDF8),
            onTap: enabled ? () => onSelect(Currency.gram) : null,
          ),
        ],
      ),
    );
  }

  Widget _pill({
    required bool selected,
    required String text,
    required Color accent,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? accent : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: selected ? accent : Colors.white54,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _WinChip extends StatelessWidget {
  final String label;
  final String value;
  final bool stars;
  final bool highlighted;

  const _WinChip({
    required this.label,
    required this.value,
    required this.stars,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFF1E2B1E) : const Color(0xFF141820),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              highlighted ? const Color(0xFF4ADE80) : const Color(0xFF2A3140),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: highlighted ? const Color(0xFF86EFAC) : Colors.white54,
                fontWeight: FontWeight.w800,
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          const SizedBox(width: 3),
          Text(stars ? '⭐' : '💎', style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}

class _RoundStatusStrip extends StatelessWidget {
  final GiftfallViewModel vm;

  const _RoundStatusStrip({required this.vm});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: vm.inFreeSpins
              ? const Color(0xFF261C3B)
              : const Color(0xFF12161E),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: vm.inFreeSpins
                ? const Color(0xFFC084FC)
                : const Color(0xFF222A38),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                vm.inFreeSpins
                    ? 'FREE SPINS  ${vm.freeSpinCurrent}/${vm.freeSpinsTotal}  •  ${vm.freeSpinsRemaining} left'
                    : vm.statusText,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: vm.inFreeSpins
                      ? const Color(0xFFE9D5FF)
                      : const Color(0xFF94A3B8),
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
              ),
            ),
            if (vm.activeMultiplierSum > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'x${vm.activeMultiplierSum}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  final GiftfallViewModel vm;
  final GameUiConfig uiConfig;
  const _Controls({required this.vm, required this.uiConfig});

  @override
  Widget build(BuildContext context) {
    final boostCost = vm.chargedBet;
    final primary = Color(uiConfig.primaryColorHex);
    final accent = Color(uiConfig.accentColorHex);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            children: [
              if (uiConfig.showBonusBoost)
                Expanded(
                  child: GestureDetector(
                    onTap: vm.isBusy ? null : vm.toggleBonusBoost,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1F29),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: vm.bonusBoost
                              ? primary
                              : const Color(0xFF2A3140),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            vm.bonusBoost ? Icons.toggle_on : Icons.toggle_off,
                            color: vm.bonusBoost ? primary : Colors.white38,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          const Expanded(
                            child: Text(
                              'Boost +25%',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (uiConfig.showBonusBoost) const SizedBox(width: 6),
              if (uiConfig.showTurbo)
                GestureDetector(
                  onTap: vm.isBusy ? null : () => vm.setTurbo(!vm.isTurbo),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 9),
                    decoration: BoxDecoration(
                      color: vm.isTurbo
                          ? const Color(0xFF172554)
                          : const Color(0xFF1A1F29),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: vm.isTurbo
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFF2A3140),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: vm.isTurbo
                              ? const Color(0xFF38BDF8)
                              : Colors.white38,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Turbo',
                          style: TextStyle(
                            color: vm.isTurbo
                                ? const Color(0xFF7DD3FC)
                                : Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (uiConfig.showTurbo) const SizedBox(width: 6),
              if (uiConfig.showBuyBonus)
                Expanded(
                  child: GestureDetector(
                    onTap: vm.isBusy ? null : () => vm.spin(buyBonus: true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3F2E0A),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: accent),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Buy bonus',
                            style: TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                            ),
                          ),
                          Text(
                            vm.currency == Currency.stars
                                ? '${vm.buyBonusCost.round()} ⭐'
                                : vm.buyBonusCost.toStringAsFixed(2),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
                            const Text('Bet',
                                style: TextStyle(
                                    color: Colors.white54, fontSize: 10)),
                            Text(
                              vm.currency == Currency.stars
                                  ? '${vm.baseBet.round()} ⭐'
                                  : vm.baseBet.toStringAsFixed(2),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (vm.bonusBoost)
                              Text(
                                'cost ${vm.currency == Currency.stars ? boostCost.round() : boostCost.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    color: Color(0xFF86EFAC), fontSize: 9.5),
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
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1F29),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    vm.autoSpin ? 'Stop' : 'Auto',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: vm.onPrimarySpinTap,
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: vm.isBusy
                          ? [accent, accent.withValues(alpha: 0.75)]
                          : [primary, primary.withValues(alpha: 0.72)],
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        vm.isBusy
                            ? Icons.fast_forward_rounded
                            : Icons.sync_rounded,
                        color: Colors.black,
                        size: 28,
                      ),
                      if (vm.isBusy)
                        const Text(
                          'SKIP',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}