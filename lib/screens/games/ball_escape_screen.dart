import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/features/ball_escape/view_models/ball_escape_view_model.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/screens/games/territory_game_screen.dart';
import 'package:terna/services/ball_escape/ball_escape_audio_service.dart';
import 'package:terna/services/haptic.dart';
import 'package:terna/widgets/ball_escape/ball_escape_canvas_widget.dart';
import 'package:terna/widgets/ball_escape/ball_escape_controls_widget.dart';
import 'package:terna/widgets/ball_escape/ball_escape_result_modal.dart';

import '../../providers/inventory/user_inventory.dart';

/// Flagship Ball Escape mini-game screen
class BallEscapeScreen extends ConsumerStatefulWidget {
  final UserInventory unv;
  const BallEscapeScreen({super.key, required this.unv});

  @override
  ConsumerState<BallEscapeScreen> createState() => _BallEscapeScreenState();
}

class _BallEscapeScreenState extends ConsumerState<BallEscapeScreen> {
  late final BallEscapeViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = BallEscapeViewModel(      inventory: widget.unv,
      onInventoryChanged: (updated) {
        ref.read(userInventoryProvider.notifier).setInventory(updated);
      },
      showToast: _showToast);
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.redAccent,
        duration: const Duration(seconds: 2),
      ),
    );
  }
  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF090A10),
          appBar: _buildAppBar(context),
          body: Stack(
            children: [
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    children: [
                      // 1. Arena Canvas Card
                      Expanded(
                        child: Center(
                          child: BallEscapeCanvasWidget(
                            currentFrame: _viewModel.currentFrame,
                            trail: _viewModel.trail,
                            sparks: _viewModel.sparks,
                            difficulty: _viewModel.difficulty,
                            bounceFlashIntensity: _viewModel.bounceFlashIntensity,
                            isPlaying: _viewModel.isPlaying,
                            isFinished: _viewModel.isFinished,
                            isWin: _viewModel.simulationResult?.isWin ?? false,
                            onToggleSound: () {
                              setState(() {
                                BallEscapeAudioService.toggleSound();
                              });
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // 2. Control Panel (Difficulty tabs, PLAY, Bet stepper)
                      BallEscapeControlsWidget(
                        difficulty: _viewModel.difficulty,
                        onDifficultyChanged: _viewModel.setDifficulty,
                        currency: _viewModel.currency,
                        onCurrencyChanged: _viewModel.setCurrency,
                        betAmount: _viewModel.betAmount,
                        onBetChanged: _viewModel.setBetAmount,
                        userBalance: _viewModel.userBalance,
                        isPlaying: _viewModel.isPlaying,
                        onPlay: () => _viewModel.play(),
                      ),
                    ],
                  ),
                ),
              ),

              // 3. Victory / Defeat Modal
              if (_viewModel.showResultModal)
                BallEscapeResultModal(
                  isWin: _viewModel.simulationResult?.isWin ?? false,
                  multiplier: _viewModel.simulationResult?.finalMultiplier ?? 1.0,
                  bet: _viewModel.betAmount,
                  payout: _viewModel.lastPayout,
                  bounces: _viewModel.simulationResult?.totalBounces ?? 0,
                  currency: _viewModel.currency,
                  onDismiss: () => _viewModel.dismissResultModal(),
                ),
            ],
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFF090A10),
      elevation: 0,
      centerTitle: false,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GestureDetector(
          onTap: () {
       //     HapticFeedbackService.lightImpact();
            BallEscapeAudioService.playClick();
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const TerritoryGameScreen()),
              );
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF141724),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Colors.white),
          ),
        ),
      ),
      title: Text(
        _viewModel.uiConfig.title,
        style: TextStyle(
          color: Color(_viewModel.uiConfig.primaryColorHex),
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
        ),
      ),
      actions: [
        if (_viewModel.uiConfig.showRtpBadge)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Text(
                'RTP ${_viewModel.uiConfig.displayRtpPercent.toStringAsFixed(0)}%',
                style: TextStyle(
                  color: Color(_viewModel.uiConfig.primaryColorHex),
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        // Balance Indicator (TON or Stars)
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF141724),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _viewModel.currency == Currency.gram ? '💎' : '⭐',
                  style: TextStyle(
                    color: _viewModel.currency == Currency.gram ? const Color(0xFF0098EA) : const Color(0xFFFBBF24),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _viewModel.currency == Currency.gram
                      ? _viewModel.userBalance.toStringAsFixed(2)
                      : _viewModel.userBalance.toInt().toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF6366F1),
                  ),
                  child: const Center(
                    child: Icon(Icons.add, size: 13, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
