import 'package:flutter/material.dart';
import 'package:terna/models/ball_escape/ball_escape_models.dart';
import 'package:terna/services/ball_escape/ball_escape_audio_service.dart';
import 'package:terna/widgets/ball_escape/ball_escape_painter.dart';

/// Interactive Canvas Widget for Ball Escape arena
class BallEscapeCanvasWidget extends StatelessWidget {
  final BallPhysicsFrame? currentFrame;
  final List<BallEscapePoint> trail;
  final List<ImpactSpark> sparks;
  final BallEscapeDifficulty difficulty;
  final double bounceFlashIntensity;
  final bool isPlaying;
  final bool isFinished;
  final bool isWin;
  final VoidCallback onToggleSound;

  const BallEscapeCanvasWidget({
    super.key,
    required this.currentFrame,
    required this.trail,
    required this.sparks,
    required this.difficulty,
    required this.bounceFlashIntensity,
    required this.isPlaying,
    required this.isFinished,
    required this.isWin,
    required this.onToggleSound,
  });

  @override
  Widget build(BuildContext context) {
    final liveMultiplier = currentFrame?.multiplier ?? 1.0;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF090A10),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.12),
            blurRadius: 32,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // 1. High-Performance Canvas
          RepaintBoundary(
            child: AspectRatio(
              aspectRatio: 400.0 / 480.0,
              child: CustomPaint(
                painter: BallEscapePainter(
                  currentFrame: currentFrame,
                  trail: trail,
                  sparks: sparks,
                  difficulty: difficulty,
                  bounceFlashIntensity: bounceFlashIntensity,
                  isWin: isWin,
                  isFinished: isFinished,
                ),
              ),
            ),
          ),

          // 2. Top HUD Bar inside Arena Card (matching screenshot)
          Positioned(
            top: 14,
            left: 14,
            right: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Left: "Each bounce: +0.1x" Badge + Audio Mute Toggle
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF161A26),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Each bounce: ',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '+${difficulty.bounceStep}x',
                            style: const TextStyle(
                              color: Color(0xFF10B981),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: difficulty == BallEscapeDifficulty.easy
                                  ? const Color(0xFF10B981).withValues(alpha: 0.2)
                                  : (difficulty == BallEscapeDifficulty.hard
                                      ? const Color(0xFFEF4444).withValues(alpha: 0.2)
                                      : const Color(0xFF6366F1).withValues(alpha: 0.2)),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Win: ${difficulty.winChancePercent}%',
                              style: TextStyle(
                                color: difficulty == BallEscapeDifficulty.easy
                                    ? const Color(0xFF34D399)
                                    : (difficulty == BallEscapeDifficulty.hard
                                        ? const Color(0xFFF87171)
                                        : const Color(0xFFA5B4FC)),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Audio toggle pill button
                    GestureDetector(
                      onTap: onToggleSound,
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF161A26),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: Icon(
                          BallEscapeAudioService.soundEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          size: 16,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ),

                // Right: Live Multiplier Indicator
                if (isPlaying || isFinished)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2563EB).withValues(alpha: 0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      '${liveMultiplier.toStringAsFixed(1)}x',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                      ),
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
