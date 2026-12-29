import 'package:flutter/material.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/ball_escape/ball_escape_models.dart';
import 'package:terna/services/ball_escape/ball_escape_audio_service.dart';
import 'package:terna/services/haptic.dart';

/// Control panel containing difficulty tabs, large PLAY button, and bet stepper
class BallEscapeControlsWidget extends StatelessWidget {
  final BallEscapeDifficulty difficulty;
  final ValueChanged<BallEscapeDifficulty> onDifficultyChanged;
  final Currency currency;
  final ValueChanged<Currency> onCurrencyChanged;
  final double betAmount;
  final ValueChanged<double> onBetChanged;
  final double userBalance;
  final bool isPlaying;
  final VoidCallback onPlay;

  const BallEscapeControlsWidget({
    super.key,
    required this.difficulty,
    required this.onDifficultyChanged,
    this.currency = Currency.stars,
    required this.onCurrencyChanged,
    required this.betAmount,
    required this.onBetChanged,
    required this.userBalance,
    required this.isPlaying,
    required this.onPlay,
  });

  void _adjustBet(double delta) {
 //   HapticFeedbackService.lightImpact();
    BallEscapeAudioService.playClick();
    final step = currency == Currency.gram ? (delta > 0 ? 0.1 : -0.1) : delta;
    final minBet = currency == Currency.gram ? 0.05 : 1.0;
    final maxBet = userBalance > minBet ? userBalance : 1000.0;
    final newBet = (betAmount + step).clamp(minBet, maxBet);
    onBetChanged(currency == Currency.gram ? double.parse(newBet.toStringAsFixed(2)) : newBet.roundToDouble());
  }

  void _multiplyBet(double factor) {
  //  HapticFeedbackService.lightImpact();
    BallEscapeAudioService.playClick();
    final minBet = currency == Currency.gram ? 0.05 : 1.0;
    final maxBet = userBalance > minBet ? userBalance : 1000.0;
    final newBet = (betAmount * factor).clamp(minBet, maxBet);
    onBetChanged(currency == Currency.gram ? double.parse(newBet.toStringAsFixed(2)) : newBet.roundToDouble());
  }

  void _setMaxBet() {
  //  HapticFeedbackService.mediumImpact();
    BallEscapeAudioService.playClick();
    if (userBalance > 0) {
      onBetChanged(currency == Currency.gram ? double.parse(userBalance.toStringAsFixed(2)) : userBalance.floorToDouble());
    }
  }

//  String get _currencySymbol => currency == Currency.gram ? 'TON' : '★';
  String get _formattedBet => currency == Currency.gram ? betAmount.toStringAsFixed(2) : betAmount.toInt().toString();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Difficulty Segmented Selector (Easy | Medium | Hard)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF141724),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: BallEscapeDifficulty.values.map((diff) {
              final isSelected = diff == difficulty;
              return Expanded(
                child: GestureDetector(
                  onTap: isPlaying
                      ? null
                      : () {
                   //       HapticFeedbackService.tap();
                          BallEscapeAudioService.playClick();
                          onDifficultyChanged(diff);
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF2A2E3D) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        diff.label,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.5),
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 10),

        // Currency Selector (TON | Stars)
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: isPlaying
                    ? null
                    : () {
            //            HapticFeedbackService.tap();
                        onCurrencyChanged(Currency.gram);
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: currency == Currency.gram ? const Color(0xFF0098EA).withValues(alpha: 0.2) : const Color(0xFF141724),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: currency == Currency.gram ? const Color(0xFF0098EA) : Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      '💎',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: isPlaying
                    ? null
                    : () {
          //              HapticFeedbackService.tap();
                        onCurrencyChanged(Currency.stars);
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: currency == Currency.stars ? const Color(0xFFFBBF24).withValues(alpha: 0.2) : const Color(0xFF141724),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: currency == Currency.stars ? const Color(0xFFFBBF24) : Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      '⭐',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // 2. Full-Width PLAY Button
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: (isPlaying || userBalance < betAmount)
                ? null
                : () {
         //           HapticFeedbackService.heavyImpact();
                    onPlay();
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              disabledBackgroundColor: const Color(0xFF1D4ED8).withValues(alpha: 0.4),
              foregroundColor: Colors.white,
              elevation: 4,
              shadowColor: const Color(0xFF2563EB).withValues(alpha: 0.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              isPlaying ? 'PLAYING...' : 'PLAY',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // 3. Bet Stepper Row (- , ★ 10 , + , x2 , MAX)
        Row(
          children: [
            // Minus Button
            _buildSmallButton(
              label: '–',
              onTap: isPlaying ? null : () => _adjustBet(-5.0),
            ),
            const SizedBox(width: 8),

            // Center Bet Display Pill
            Expanded(
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF141724),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        currency == Currency.gram ? '💎' : '★',
                        style: TextStyle(
                          color: currency == Currency.gram ? const Color(0xFF0098EA) : const Color(0xFFFBBF24),
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formattedBet,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Plus Button
            _buildSmallButton(
              label: '+',
              onTap: isPlaying ? null : () => _adjustBet(5.0),
            ),
            const SizedBox(width: 8),

            // x2 Button
            _buildSmallButton(
              label: 'x2',
              onTap: isPlaying ? null : () => _multiplyBet(2.0),
              textColor: const Color(0xFFA5B4FC),
            ),
            const SizedBox(width: 8),

            // MAX Button
            _buildSmallButton(
              label: 'MAX',
              onTap: isPlaying ? null : _setMaxBet,
              textColor: const Color(0xFFA5B4FC),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSmallButton({
    required String label,
    required VoidCallback? onTap,
    Color textColor = Colors.white,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        constraints: const BoxConstraints(minWidth: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF181C28),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: onTap == null ? textColor.withValues(alpha: 0.4) : textColor,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
