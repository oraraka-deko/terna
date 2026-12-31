import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/core/daily_big_win_recorder.dart';
import 'package:terna/core/game_replay_models.dart';
import 'package:terna/core/game_ui_config.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/cases/cases_models.dart';
import 'package:terna/models/gifts/gift_item.dart';
import 'package:terna/providers/inventory/user_inventory.dart';
import 'package:terna/services/cases/cases_daily_store.dart';
import 'package:terna/services/cases/cases_engine.dart';
import 'package:terna/services/cases/cases_presets.dart';
import 'package:terna/services/gift_shop/gift_shop_audio_service.dart';
import 'package:terna/widgets/upgrade_game/gift_visual_widget.dart';

class CasesGameScreen extends ConsumerStatefulWidget {
  const CasesGameScreen({super.key});

  @override
  ConsumerState<CasesGameScreen> createState() => _CasesGameScreenState();
}

class _CasesGameScreenState extends ConsumerState<CasesGameScreen>
    with SingleTickerProviderStateMixin {
  static const double _tileWidth = 104;

  final _daily = CasesDailyStore();
  final GameUiConfig _uiConfig = GameUiConfig.forGame('cases');
  CasePreset? _selected;
  bool _unboxView = false;
  Currency _currency = Currency.stars;
  bool _demo = false;
  bool _skipAnimation = false;
  bool _unboxing = false;
  bool _dailyClaimed = false;
  DateTime? _nextReset;
  String _countdown = '00:00:00';
  Timer? _countdownTimer;
  List<CaseDropItem> _reel = [];
  CaseDropItem? _won;
  double _offset = 0;
  int _nonce = 1;
  AnimationController? _spin;

  @override
  void initState() {
    super.initState();
    _loadDaily();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _spin?.dispose();
    super.dispose();
  }

  Future<void> _loadDaily() async {
    final claimed = await _daily.claimedToday();
    final reset = await _daily.nextResetAt();
    if (!mounted) return;
    setState(() {
      _dailyClaimed = claimed;
      _nextReset = reset;
    });
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    if (!_dailyClaimed) return;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final target = _nextReset ?? DateTime.now();
      final diff = target.difference(DateTime.now());
      if (diff.isNegative) {
        setState(() {
          _dailyClaimed = false;
          _countdown = '00:00:00';
        });
        _countdownTimer?.cancel();
        return;
      }
      String two(int n) => n.toString().padLeft(2, '0');
      setState(() {
        _countdown =
            '${two(diff.inHours)}:${two(diff.inMinutes % 60)}:${two(diff.inSeconds % 60)}';
      });
    });
  }

  void _selectCase(CasePreset preset) {
    GiftShopAudioService.playTap();
    setState(() {
      _selected = preset;
      _unboxView = true;
      _won = null;
      _offset = 0;
      _reel = CasesEngine.previewReel(preset.pool);
    });
  }

  Future<void> _animateTo(double target) async {
    _spin?.dispose();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7000),
    );
    final start = _offset;
    var lastTick = (start / _tileWidth).floor();

    double ease(double t) {
      if (t < 0.25) return pow(t / 0.25, 1.4).toDouble() * 0.35;
      final n = (t - 0.25) / 0.75;
      var progress = 1 - pow(1 - n, 3.8).toDouble();
      var easeOut = 0.35 + 0.65 * progress;
      if (t > 0.97) {
        final settleT = (t - 0.97) / 0.03;
        easeOut = min(1.0, easeOut + sin(settleT * pi) * 0.0015);
      }
      return easeOut;
    }

    final completer = Completer<void>();
    _spin!.addListener(() {
      final x = start + (target - start) * ease(_spin!.value);
      if (mounted) setState(() => _offset = x);
      final tile = (x / _tileWidth).floor();
      if (tile > lastTick) {
        GiftShopAudioService.playReelTick();
        lastTick = tile;
      }
    });
    _spin!.forward().whenComplete(() {
      if (mounted) setState(() => _offset = target);
      completer.complete();
    });
    return completer.future;
  }

  Future<void> _openCase() async {
    final preset = _selected;
    if (preset == null || _unboxing) return;
    final inventory = ref.read(userInventoryProvider).value;
    if (inventory == null) return;

    if (preset.isFree && _dailyClaimed && !_demo) {
      GiftShopAudioService.playBetClosed();
      _toast('Daily free case already opened today. Next reset in $_countdown');
      return;
    }

    final cost = preset.isFree
        ? 0.0
        : (_currency == Currency.gram ? preset.priceGram : preset.priceStars.toDouble());
    final balance = _currency == Currency.gram
        ? inventory.gramBalance
        : inventory.starsBalance.toDouble();
    if (!_demo && cost > 0 && balance < cost) {
      GiftShopAudioService.playBetClosed();
      _toast('Insufficient balance. Required: $cost');
      return;
    }

    GiftShopAudioService.playBetPlaced();
    setState(() {
      _unboxing = true;
      _won = null;
    });

    final result = CasesEngine.open(preset: preset, nonce: _nonce);
    _nonce++;
    if (!result.success || result.wonItem == null) {
      setState(() => _unboxing = false);
      _toast(result.errorMessage ?? 'Failed to open case');
      return;
    }

    setState(() => _reel = result.reelStrip);
    var target = result.winIndex * _tileWidth;
    target += (Random().nextDouble() - 0.5) * 36;

    if (_skipAnimation) {
      setState(() => _offset = target);
    } else {
      await _animateTo(target);
    }

    if (!_demo) {
      var next = inventory;
      if (cost > 0) {
        if (_currency == Currency.gram) {
          next = next.copyWith(
            gramBalance: double.parse((next.gramBalance - cost).toStringAsFixed(4)),
          );
        } else {
          next = next.copyWith(starsBalance: next.starsBalance - cost.round());
        }
      }
      final won = result.wonItem!;
      if (won.rewardType == CaseRewardType.gram) {
        next = next.copyWith(
          gramBalance: double.parse((next.gramBalance + won.gramValue).toStringAsFixed(4)),
        );
      } else if (won.rewardType == CaseRewardType.stars) {
        next = next.copyWith(starsBalance: next.starsBalance + won.starsValue);
      } else if (won.giftId != null) {
        next = next.copyWith(
          ownedGifts: [
            ...next.ownedGifts,
            GiftItem(
              giftId: won.giftId!,
              name: won.name,
              priceStars: won.starsValue > 0 ? won.starsValue : 25,
              priceGram: won.gramValue,
              editionNumber: '#${DateTime.now().millisecondsSinceEpoch % 900000 + 100000}',
              isUpgradeable: won.rarity == 'legendary' || won.rarity == 'epic',
            ),
          ],
        );
      }
      await ref.read(userInventoryProvider.notifier).setInventory(next);
      if (preset.isFree) {
        await _daily.markClaimed();
        await _loadDaily();
      }
    }

    GiftShopAudioService.playSuccess();
    final won = result.wonItem!;
    final payout = won.rewardType == CaseRewardType.gram
        ? won.gramValue
        : (won.starsValue > 0 ? won.starsValue.toDouble() : won.gramValue);
    final multiplier = cost <= 0 ? (payout > 0 ? 1.0 : 0.0) : payout / cost;
    unawaited(DailyBigWinRecorder.save(GameReplayRecord(
      gameId: 'cases',
      roundId: 'cases-$_nonce-${DateTime.now().millisecondsSinceEpoch}',
      serverSeedHash: '',
      clientSeed: 'cases',
      nonce: _nonce,
      bet: cost,
      winAmount: payout,
      multiplier: multiplier,
      proofHash: '',
      steps: [
        ReplayStepEvent(
          type: 'reel',
          delayMs: 240,
          payload: {
            'names': result.reelStrip.map((e) => e.name).toList(),
            'winIndex': result.winIndex,
            'wonName': won.name,
            'colorValue': won.colorValue,
          },
        ),
      ],
    )));
    if (mounted) {
      setState(() {
        _unboxing = false;
        _won = result.wonItem;
      });
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final inventory = ref.watch(userInventoryProvider).value;
    return Scaffold(
      backgroundColor: const Color(0xFF090B14),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
          child: Column(
            children: [
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _unboxing
                        ? null
                        : () {
                            if (_unboxView) {
                              setState(() => _unboxView = false);
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: Text(_unboxView ? 'All Cases' : 'Games'),
                  ),
                  const Spacer(),
                  _chip('STARS', _currency == Currency.stars, const Color(0xFFFBBF24), () {
                    if (!_unboxing) setState(() => _currency = Currency.stars);
                  }),
                  const SizedBox(width: 4),
                  _chip('GRAM', _currency == Currency.gram, const Color(0xFF06B6D4), () {
                    if (!_unboxing) setState(() => _currency = Currency.gram);
                  }),
                  const SizedBox(width: 8),
                  _chip('DEMO', _demo, const Color(0xFF34D399), () {
                    if (!_unboxing) setState(() => _demo = !_demo);
                  }),
                  if (_uiConfig.showRtpBadge) ...[
                    const SizedBox(width: 6),
                    Text(
                      'RTP ${_uiConfig.displayRtpPercent.toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: Color(_uiConfig.primaryColorHex),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _unboxView && _selected != null
                    ? _buildUnbox(inventory?.starsBalance ?? 0, inventory?.gramBalance ?? 0)
                    : _buildCatalog(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, bool active, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: active ? color : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.black : Colors.white54,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Widget _buildCatalog() {
    return ListView(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'GIFT CASES',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Unbox official gifts, GRAM tokens & Stars with local Provably Fair odds',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: kDefaultCasePresets.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, index) {
            final preset = kDefaultCasePresets[index];
            final cost = preset.isFree
                ? 'FREE DAILY'
                : (_currency == Currency.gram
                    ? preset.priceGram.toStringAsFixed(2)
                    : '${preset.priceStars}');
            return GestureDetector(
              onTap: () => _selectCase(preset),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F111C),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preset.name.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${preset.pool.length} ITEMS',
                      style: const TextStyle(
                        color: Color(0xFFD8B4FE),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    if (preset.featuredGiftId != null)
                      Center(
                        child: GiftVisualWidget(
                          giftId: preset.featuredGiftId,
                          name: preset.name,
                          size: 64,
                          animateOnHover: true,
                        ),
                      ),
                    const Spacer(),
                    Text(
                      preset.isFree && _dailyClaimed ? _countdown : cost,
                      style: TextStyle(
                        color: Color(preset.colorValue),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildUnbox(int stars, double gram) {
    final preset = _selected!;
    return ListView(
      children: [
        Text(
          preset.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          preset.description,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Text(
          'Balance: $stars ⭐  •  ${gram.toStringAsFixed(2)} GRAM',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 12),
        Container(
          height: 150,
          decoration: BoxDecoration(
            color: const Color(0xFF090B14),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return ClipRect(
                child: Stack(
                  children: [
                    Positioned(
                      left: constraints.maxWidth / 2 - _offset - 48,
                      top: 18,
                      child: Row(
                        children: [
                          for (var i = 0; i < _reel.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            _CaseTile(item: _reel[i]),
                          ],
                        ],
                      ),
                    ),
                    const Align(
                      alignment: Alignment.topCenter,
                      child: Icon(Icons.arrow_drop_down, color: Color(0xFFA3E635)),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (_won != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF064E3B).withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
            ),
            child: Text(
              _demo ? 'Demo win: ${_won!.name}' : 'You won ${_won!.name}!',
              style: const TextStyle(
                color: Color(0xFFA7F3D0),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        SwitchListTile(
          value: _skipAnimation,
          onChanged: _unboxing ? null : (v) => setState(() => _skipAnimation = v),
          title: const Text('Skip animation', style: TextStyle(color: Colors.white)),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _unboxing ? null : _openCase,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(
              _unboxing
                  ? 'Opening...'
                  : preset.isFree
                      ? 'Open Daily Case'
                      : 'Open — ${_currency == Currency.gram ? preset.priceGram.toStringAsFixed(2) : preset.priceStars}',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }
}

class _CaseTile extends StatelessWidget {
  final CaseDropItem item;
  const _CaseTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 112,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF181D2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(item.colorValue).withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Expanded(
            child: item.rewardType == CaseRewardType.gram
                ? const Icon(Icons.diamond_rounded, color: Color(0xFF22D3EE), size: 36)
                : item.rewardType == CaseRewardType.stars
                    ? const Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 36)
                    : GiftVisualWidget(
                        giftId: item.giftId,
                        name: item.name,
                        size: 48,
                      ),
          ),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}