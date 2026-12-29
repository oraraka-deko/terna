import 'package:flutter/material.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/services/ball_escape/ball_escape_audio_service.dart';
import 'package:terna/services/haptic.dart';

/// Modal dialog presented at the end of a round
class BallEscapeResultModal extends StatelessWidget {
  final bool isWin;
  final double multiplier;
  final double bet;
  final double payout;
  final int bounces;
  final Currency currency;
  final VoidCallback onDismiss;

  const BallEscapeResultModal({
    super.key,
    required this.isWin,
    required this.multiplier,
    required this.bet,
    required this.payout,
    required this.bounces,
    this.currency = Currency.stars,
    required this.onDismiss,
  });

  String _formatPayout() {
    final symbol = currency == Currency.gram ? '💎' : '⭐';
    if (!isWin) return '0 $symbol';
    if (currency == Currency.gram) {
      return '+${payout.toStringAsFixed(2)} $symbol';
    }
    return '+${payout.toInt()} $symbol';
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = isWin ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF111420),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: themeColor.withValues(alpha: 0.35), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: themeColor.withValues(alpha: 0.25),
              blurRadius: 36,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Floating badge icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: themeColor.withValues(alpha: 0.15),
                border: Border.all(color: themeColor.withValues(alpha: 0.5), width: 2),
              ),
              child: Center(
                child: Text(
                  isWin ? '💰' : '💀',
                  style: const TextStyle(fontSize: 36),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header title
            Text(
              isWin ? 'ESCAPED & WON!' : 'TRAPPED & LOST',
              style: TextStyle(
                color: themeColor,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 8),

            // Subtitle
            Text(
              isWin
                  ? 'Ball escaped and landed safely in the fortune zone!'
                  : 'Ball fell into the skull zone on the right side.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),

            // Stats grid
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF161A26),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn('Bounces', '$bounces'),
                  Container(width: 1, height: 32, color: Colors.white.withValues(alpha: 0.1)),
                  _buildStatColumn('Multiplier', '${multiplier.toStringAsFixed(1)}x',
                      valueColor: const Color(0xFFFBBF24)),
                  Container(width: 1, height: 32, color: Colors.white.withValues(alpha: 0.1)),
                  _buildStatColumn('Payout', _formatPayout(),
                      valueColor: themeColor),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Action button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
          //        HapticFeedbackService.lightImpact();
                  BallEscapeAudioService.playClick();
                  onDismiss();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  isWin ? 'COLLECT REWARD' : 'TRY AGAIN',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, {Color valueColor = Colors.white}) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}
