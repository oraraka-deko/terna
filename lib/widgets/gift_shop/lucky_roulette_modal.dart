import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/gift_shop/lucky_buy_models.dart';
import 'package:terna/models/gifts/gift_item.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/services/gift_shop/gift_shop_audio_service.dart';
import 'package:terna/services/gift_shop/lucky_buy_engine.dart';
import 'package:terna/widgets/gift_shop/lucky_roulette_reel_widget.dart';
import 'package:terna/widgets/upgrade_game/gift_visual_widget.dart';

typedef LuckyBuySpinHandler = Future<LuckyBuySpinResult> Function(
  LuckyBuySpinRequest request,
);

/// Lucky buy roulette modal ported from area_game [LuckyRouletteModal].
class LuckyRouletteModal extends StatefulWidget {
  final GiftItem gift;
  final Currency initialCurrency;
  final UserInventory inventory;
  final LuckyBuySpinHandler onSpin;

  const LuckyRouletteModal({
    super.key,
    required this.gift,
    required this.initialCurrency,
    required this.inventory,
    required this.onSpin,
  });

  static Future<void> show(
    BuildContext context, {
    required GiftItem gift,
    required Currency currency,
    required UserInventory inventory,
    required LuckyBuySpinHandler onSpin,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (ctx) => LuckyRouletteModal(
        gift: gift,
        initialCurrency: currency,
        inventory: inventory,
        onSpin: onSpin,
      ),
    );
  }

  @override
  State<LuckyRouletteModal> createState() => _LuckyRouletteModalState();
}

class _LuckyRouletteModalState extends State<LuckyRouletteModal>
    with SingleTickerProviderStateMixin {
  late Currency _activeCurrency;
  int _winChance = 38;
  bool _isDemo = false;
  bool _skipAnimation = false;
  bool _isSpinning = false;
  List<LuckyReelTile> _reelTiles = [];
  double _reelOffset = LuckyRouletteReelWidget.offsetForIndex(5);
  ({bool won, double rollPercentile})? _wonOutcome;

  AnimationController? _spinController;
  Completer<void>? _spinAnimCompleter;

  @override
  void initState() {
    super.initState();
    _activeCurrency = widget.initialCurrency;
    _reelTiles = LuckyBuyEngine.buildPreviewStrip(
      gift: widget.gift,
      winChancePercent: _winChance,
    );
    _reelOffset = LuckyRouletteReelWidget.offsetForIndex(5);
  }

  @override
  void dispose() {
    _spinController?.dispose();
    super.dispose();
  }

  String get _giftIdSuffix {
    final id = widget.gift.giftId;
    return id.length <= 6 ? id : id.substring(id.length - 6);
  }

  double get _spinPrice => LuckyBuyEngine.computeSpinPrice(
        gift: widget.gift,
        currency: _activeCurrency,
        winChancePercent: _winChance,
      );

  void _regeneratePreviewStrip() {
    if (_isSpinning) return;
    setState(() {
      _reelTiles = LuckyBuyEngine.buildPreviewStrip(
        gift: widget.gift,
        winChancePercent: _winChance,
      );
      _reelOffset = LuckyRouletteReelWidget.offsetForIndex(5);
    });
  }

  double _tileTargetOffset(int winIndex, LuckyBuySpinResult data) {
    var target = LuckyRouletteReelWidget.offsetForIndex(winIndex);
    final rng = Random();
    if (data.won) {
      target += (rng.nextDouble() - 0.5) * 32;
    } else if (data.reelStrip.length > winIndex) {
      final strip = data.reelStrip;
      if (winIndex > 0 &&
          !strip[winIndex - 1].isFailure) {
        target = winIndex * LuckyRouletteReelWidget.tileWidth +
            14 +
            rng.nextDouble() * 8;
      } else if (winIndex + 1 < strip.length &&
          !strip[winIndex + 1].isFailure) {
        target = winIndex * LuckyRouletteReelWidget.tileWidth +
            82 +
            rng.nextDouble() * 8;
      } else {
        target += (rng.nextDouble() - 0.5) * 36;
      }
    }
    return target;
  }

  Future<void> _runReelAnimation(double targetOffset) async {
    _spinController?.dispose();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7200),
    );
    final start = _reelOffset;
    _spinAnimCompleter = Completer<void>();

    double easeValue(double t) {
      if (t < 0.25) {
        return pow(t / 0.25, 1.4).toDouble() * 0.35;
      }
      final normalizedT = (t - 0.25) / 0.75;
      var progress = 1 - pow(1 - normalizedT, 3.8).toDouble();
      var easeOut = 0.35 + 0.65 * progress;
      if (t > 0.97) {
        final settleT = (t - 0.97) / 0.03;
        final damp = sin(settleT * pi) * 0.0015;
        easeOut = min(1.0, easeOut + damp);
      }
      return easeOut;
    }

    var lastTickTile = (start / LuckyRouletteReelWidget.tileWidth).floor();
    _spinController!.addListener(() {
      final t = _spinController!.value;
      final eased = easeValue(t);
      final currentX = start + (targetOffset - start) * eased;
      if (mounted) setState(() => _reelOffset = currentX);

      final tile = (currentX / LuckyRouletteReelWidget.tileWidth).floor();
      if (tile > lastTickTile) {
        GiftShopAudioService.playReelTick();
        lastTickTile = tile;
      }
    });

    _spinController!.forward().whenComplete(() {
      if (mounted) setState(() => _reelOffset = targetOffset);
      _spinAnimCompleter?.complete();
    });

    return _spinAnimCompleter!.future;
  }

  Future<void> _handleSpin() async {
    if (_isSpinning) return;

    final balance = _activeCurrency == Currency.gram
        ? widget.inventory.gramBalance
        : widget.inventory.starsBalance.toDouble();
    if (!_isDemo && balance < _spinPrice) {
      GiftShopAudioService.playBetClosed();
      _showSnack(
        'Insufficient balance. Required: ${_formatAmount(_spinPrice)} '
        '${_activeCurrency == Currency.gram ? 'GRAM' : 'Stars'}',
        isError: true,
      );
      return;
    }

    GiftShopAudioService.playBetPlaced();
    setState(() {
      _isSpinning = true;
      _wonOutcome = null;
    });

    final initialOffset = LuckyRouletteReelWidget.offsetForIndex(5);

    try {
      final result = await widget.onSpin(
        LuckyBuySpinRequest(
          targetGift: widget.gift,
          winChancePercent: _winChance,
          currency: _activeCurrency,
          isDemo: _isDemo,
        ),
      );
      if (!result.success) {
        throw Exception(result.errorMessage ?? 'Spin failed');
      }

      if (result.reelStrip.isNotEmpty) {
        setState(() {
          _reelTiles = result.reelStrip;
          _reelOffset = initialOffset;
        });
      }

      final targetOffset = _tileTargetOffset(result.winIndex, result);

      if (_skipAnimation) {
        setState(() => _reelOffset = targetOffset);
      } else {
        await _runReelAnimation(targetOffset);
      }

      _completeOutcome(result);
    } catch (err) {
      _spinController?.stop();
      if (mounted) {
        setState(() {
          _isSpinning = false;
          _reelOffset = initialOffset;
        });
      }
      GiftShopAudioService.playBetClosed();
      _showSnack(err.toString().replaceFirst('Exception: ', ''), isError: true);
    }
  }

  void _completeOutcome(LuckyBuySpinResult data) {
    if (!mounted) return;
    setState(() {
      _isSpinning = false;
      _wonOutcome = (won: data.won, rollPercentile: data.rollPercentile);
    });

    if (data.won) {
      GiftShopAudioService.playSuccess();
    } else {
      GiftShopAudioService.playBetClosed();
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFF7F1D1D) : const Color(0xFF1E293B),
      ),
    );
  }

  String _formatAmount(double amount) {
    return _activeCurrency == Currency.gram
        ? amount.toStringAsFixed(2)
        : amount.round().toString();
  }

  @override
  Widget build(BuildContext context) {
    final gift = widget.gift;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0E101A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: Color(0x1AFFFFFF)),
            left: BorderSide(color: Color(0x1AFFFFFF)),
            right: BorderSide(color: Color(0x1AFFFFFF)),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  'Lucky Roulette',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                _CurrencyToggle(
                  active: _activeCurrency,
                  enabled: !_isSpinning,
                  onChanged: (c) => setState(() => _activeCurrency = c),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _isSpinning ? null : () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _TargetGiftHeader(gift: gift, giftIdSuffix: _giftIdSuffix),
            const SizedBox(height: 12),
            Container(
              height: 144,
              decoration: BoxDecoration(
                color: const Color(0xFF090B14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              alignment: Alignment.center,
              child: LuckyRouletteReelWidget(
                tiles: _reelTiles,
                offsetPx: _reelOffset,
                targetGiftIdSuffix: _giftIdSuffix,
              ),
            ),
            if (_wonOutcome != null) ...[
              const SizedBox(height: 12),
              _OutcomeBanner(
                won: _wonOutcome!.won,
                gift: gift,
                isDemo: _isDemo,
                rollPercentile: _wonOutcome!.rollPercentile,
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF121422),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text(
                        'Win chance',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$_winChance%',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: const Color(0xFFEAB308),
                      inactiveTrackColor: const Color(0xFF252A3D),
                      thumbColor: const Color(0xFFEAB308),
                      overlayColor: const Color(0x33EAB308),
                    ),
                    child: Slider(
                      min: 1,
                      max: 95,
                      divisions: 94,
                      value: _winChance.toDouble(),
                      onChanged: _isSpinning
                          ? null
                          : (v) {
                              setState(() => _winChance = v.round());
                              _regeneratePreviewStrip();
                            },
                    ),
                  ),
                  _ToggleRow(
                    label: 'Demo',
                    value: _isDemo,
                    enabled: !_isSpinning,
                    onChanged: (v) => setState(() => _isDemo = v),
                  ),
                  _ToggleRow(
                    label: 'Skip animation',
                    value: _skipAnimation,
                    enabled: !_isSpinning,
                    onChanged: (v) => setState(() => _skipAnimation = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isSpinning ? null : _handleSpin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  disabledBackgroundColor: const Color(0xFF1E3A5F),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Spin — ${_formatAmount(_spinPrice)} '
                  '${_activeCurrency == Currency.gram ? '💎' : '⭐'}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _CurrencyToggle extends StatelessWidget {
  final Currency active;
  final bool enabled;
  final ValueChanged<Currency> onChanged;

  const _CurrencyToggle({
    required this.active,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _chip('GRAM', Currency.gram, const Color(0xFF22D3EE)),
          _chip('STARS', Currency.stars, const Color(0xFFFBBF24)),
        ],
      ),
    );
  }

  Widget _chip(String label, Currency currency, Color activeColor) {
    final selected = active == currency;
    return GestureDetector(
      onTap: enabled ? () => onChanged(currency) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w900,
            color: selected ? Colors.black : Colors.white.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _TargetGiftHeader extends StatelessWidget {
  final GiftItem gift;
  final String giftIdSuffix;

  const _TargetGiftHeader({required this.gift, required this.giftIdSuffix});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: GiftVisualWidget(
              giftId: gift.giftId,
              name: gift.name,
              size: 52,
              animate: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gift.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '💎 ${gift.priceGram.toStringAsFixed(2)} GRAM',
                      style: const TextStyle(
                        color: Color(0xFF67E8F9),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '⭐ ${gift.priceStars}',
                      style: const TextStyle(
                        color: Color(0xFFFCD34D),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                Text(
                  'Target Gift ID: #$giftIdSuffix',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 9,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OutcomeBanner extends StatelessWidget {
  final bool won;
  final GiftItem gift;
  final bool isDemo;
  final double rollPercentile;

  const _OutcomeBanner({
    required this.won,
    required this.gift,
    required this.isDemo,
    required this.rollPercentile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: won
              ? const Color(0xFF10B981).withValues(alpha: 0.5)
              : const Color(0xFFEF4444).withValues(alpha: 0.4),
        ),
        gradient: LinearGradient(
          colors: won
              ? [
                  const Color(0xFF064E3B).withValues(alpha: 0.6),
                  const Color(0xFF581C87).withValues(alpha: 0.3),
                ]
              : [const Color(0xFF450A0A).withValues(alpha: 0.5)],
        ),
      ),
      child: Row(
        children: [
          if (won)
            SizedBox(
              width: 48,
              height: 48,
              child: GiftVisualWidget(
                giftId: gift.giftId,
                name: gift.name,
                size: 44,
                animate: true,
              ),
            )
          else
            const Icon(Icons.cancel_rounded, color: Color(0xFFF87171), size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  won ? '🎉 Hit! Won ${gift.name}!' : 'Failure (Empty Tile)',
                  style: TextStyle(
                    color: won ? const Color(0xFFA7F3D0) : const Color(0xFFFCA5A5),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  won
                      ? (isDemo
                          ? 'Demo simulation successful!'
                          : 'Added directly to your Gifts & Inventory!')
                      : 'Better luck next spin!',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'ROLL',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                ),
              ),
              Text(
                '${rollPercentile.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: won ? const Color(0xFF34D399) : const Color(0xFFF87171),
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Switch.adaptive(
            value: value,
            onChanged: enabled ? onChanged : null,
            activeTrackColor: const Color(0xFFA3E635),
          ),
        ],
      ),
    );
  }
}