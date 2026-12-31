import 'package:flutter/material.dart';
import 'package:terna/models/gift_shop/lucky_buy_models.dart';
import 'package:terna/widgets/upgrade_game/gift_visual_widget.dart';

/// Horizontal reel strip for lucky buy.
/// [offsetPx] is the distance from the strip start to the viewport center,
/// matching area_game: `left: 50%; transform: translateX(-offset)`.
class LuckyRouletteReelWidget extends StatelessWidget {
  static const double tileWidth = 104;
  static const double tileGap = 8;
  static const double tileVisualWidth = 96;
  static const double tileHeight = 112;

  final List<LuckyReelTile> tiles;
  final double offsetPx;
  final String targetGiftIdSuffix;

  const LuckyRouletteReelWidget({
    super.key,
    required this.tiles,
    required this.offsetPx,
    required this.targetGiftIdSuffix,
  });

  static double offsetForIndex(int index) => index * tileWidth + tileVisualWidth / 2;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: tileHeight + 16,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewportCenter = constraints.maxWidth / 2;
          return Stack(
            alignment: Alignment.center,
            children: [
              ClipRect(
                child: SizedBox(
                  width: constraints.maxWidth,
                  height: tileHeight + 16,
                  child: Stack(
                    children: [
                      Positioned(
                        left: viewportCenter - offsetPx,
                        top: 8,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < tiles.length; i++) ...[
                              if (i > 0) const SizedBox(width: tileGap),
                              _ReelTile(
                                tile: tiles[i],
                                giftIdSuffix: targetGiftIdSuffix,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                top: 2,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: Size(16, 10),
                    painter: _ArrowPainter(pointDown: false),
                  ),
                ),
              ),
              const Positioned(
                bottom: 2,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: Size(16, 10),
                    painter: _ArrowPainter(pointDown: true),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReelTile extends StatelessWidget {
  final LuckyReelTile tile;
  final String giftIdSuffix;

  const _ReelTile({required this.tile, required this.giftIdSuffix});

  @override
  Widget build(BuildContext context) {
    if (tile.isFailure) {
      return Container(
        width: LuckyRouletteReelWidget.tileVisualWidth,
        height: LuckyRouletteReelWidget.tileHeight,
        decoration: BoxDecoration(
          color: const Color(0xFF121422),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Center(
                child: Text(
                  '💀',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Empty',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '0x Loss',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.2),
                fontSize: 9,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: LuckyRouletteReelWidget.tileVisualWidth,
      height: LuckyRouletteReelWidget.tileHeight,
      decoration: BoxDecoration(
        color: const Color(0xFF181D2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFA855F7).withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFA855F7).withValues(alpha: 0.15),
            blurRadius: 15,
          ),
        ],
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                GiftVisualWidget(
                  giftId: tile.giftId,
                  name: tile.name,
                  size: 44,
                  animate: false,
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '💎 ${tile.floorGram.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Color(0xFF67E8F9),
                        fontSize: 7,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tile.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '#$giftIdSuffix',
            maxLines: 1,
            style: TextStyle(
              color: const Color(0xFFD8B4FE).withValues(alpha: 0.8),
              fontSize: 8,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  final bool pointDown;

  const _ArrowPainter({required this.pointDown});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFA3E635)
      ..style = PaintingStyle.fill;

    final path = Path();
    if (pointDown) {
      path.moveTo(size.width / 2, size.height);
      path.lineTo(0, 0);
      path.lineTo(size.width, 0);
    } else {
      path.moveTo(size.width / 2, 0);
      path.lineTo(0, size.height);
      path.lineTo(size.width, size.height);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}