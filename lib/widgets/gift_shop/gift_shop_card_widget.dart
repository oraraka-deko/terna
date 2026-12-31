import 'package:flutter/material.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/gifts/gift_item.dart';
import '../../services/gift_shop/gift_shop_audio_service.dart';
import '../upgrade_game/gift_visual_widget.dart';

/// Single Gift Card widget:
/// - Squircle container with custom gradient backdrop
/// - Clover (lucky buy) & upgrade shortcuts in top corners
/// - Interactive optimization: uses static image by default, and plays Lottie .tgs
///   animation automatically when mouse hovers or user touches the card.
/// - Opens full animated details view on tap.
/// - Blue price pill for direct purchase.
class GiftShopCardWidget extends StatefulWidget {
  final GiftItem item;
  final Currency currentCurrency;
  final VoidCallback onBuy;
  final VoidCallback onDetails;
  final VoidCallback onLuckyBuy;
  final VoidCallback onUpgrade;

  const GiftShopCardWidget({
    super.key,
    required this.item,
    required this.currentCurrency,
    required this.onBuy,
    required this.onDetails,
    required this.onLuckyBuy,
    required this.onUpgrade,
  });

  @override
  State<GiftShopCardWidget> createState() => _GiftShopCardWidgetState();
}

class _GiftShopCardWidgetState extends State<GiftShopCardWidget> {
  bool _isHoveredOrTouched = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHoveredOrTouched = true),
      onExit: (_) => setState(() => _isHoveredOrTouched = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isHoveredOrTouched = true),
        onTapUp: (_) => setState(() => _isHoveredOrTouched = false),
        onTapCancel: () => setState(() => _isHoveredOrTouched = false),
        onTap: widget.onDetails,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: item.backgroundGradient,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            boxShadow: [
              BoxShadow(
                color: item.backgroundGradient.first.withValues(
                  alpha: _isHoveredOrTouched ? 0.45 : 0.25,
                ),
                blurRadius: _isHoveredOrTouched ? 16 : 12,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: _isHoveredOrTouched
                  ? Colors.white.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.08),
              width: _isHoveredOrTouched ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _GameShortcutButton(
                          icon: Icons.eco_rounded,
                          tooltip: 'Lucky Buy',
                          accent: const Color(0xFF34D399),
                          onTap: () {
                            GiftShopAudioService.playTap();
                            widget.onLuckyBuy();
                          },
                        ),
                        const Spacer(),
                        if (item.releaseTag != null)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444).withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.releaseTag!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        const Spacer(),
                        _GameShortcutButton(
                          icon: Icons.gps_fixed_rounded,
                          tooltip: 'Upgrade to this gift',
                          accent: const Color(0xFFC084FC),
                          onTap: () {
                            GiftShopAudioService.playTap();
                            widget.onUpgrade();
                          },
                        ),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: GiftVisualWidget(
                          giftId: item.giftId,
                          name: item.name,
                          size: 96,
                          animate: _isHoveredOrTouched,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.editionNumber,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.45),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: widget.onBuy,
                      child: Container(
                        height: 34,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E88E5),
                          borderRadius: BorderRadius.circular(17),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1E88E5).withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.currentCurrency == Currency.stars
                                  ? '${item.priceStars}'
                                  : item.priceGram.toStringAsFixed(2),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              widget.currentCurrency == Currency.stars
                                  ? Icons.star_rounded
                                  : Icons.diamond_rounded,
                              color: widget.currentCurrency == Currency.stars
                                  ? const Color(0xFFFBBF24)
                                  : Colors.white,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameShortcutButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color accent;
  final VoidCallback onTap;

  const _GameShortcutButton({
    required this.icon,
    required this.tooltip,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: accent.withValues(alpha: 0.45)),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.15),
                blurRadius: 8,
              ),
            ],
          ),
          child: Icon(icon, size: 15, color: accent),
        ),
      ),
    );
  }
}