import 'package:flutter/material.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/gifts/gift_item.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import '../upgrade_game/gift_visual_widget.dart';

enum _InventoryFilter { all, gifts, nft }

/// Gift Shop owned-gifts page with InventoryScreen logics, running locally.
class GiftShopMyGiftsWidget extends StatefulWidget {
  final UserInventory inventory;
  final ValueChanged<GiftItem> onGiftTap;
  final void Function(GiftItem gift, Currency currency) onSell;
  final VoidCallback onOpenShop;

  const GiftShopMyGiftsWidget({
    super.key,
    required this.inventory,
    required this.onGiftTap,
    required this.onSell,
    required this.onOpenShop,
  });

  @override
  State<GiftShopMyGiftsWidget> createState() => _GiftShopMyGiftsWidgetState();
}

class _GiftShopMyGiftsWidgetState extends State<GiftShopMyGiftsWidget> {
  _InventoryFilter _filter = _InventoryFilter.all;
  String _query = '';
  String? _feedback;
  bool _feedbackOk = true;

  List<GiftItem> get _filtered {
    return widget.inventory.ownedGifts.where((gift) {
      if (_filter == _InventoryFilter.nft && !gift.isUpgradeable) return false;
      if (_query.trim().isNotEmpty) {
        final q = _query.trim().toLowerCase();
        final modelHit = gift.sampleModelNames.any((m) => m.toLowerCase().contains(q));
        return gift.name.toLowerCase().contains(q) ||
            gift.editionNumber.toLowerCase().contains(q) ||
            modelHit;
      }
      return true;
    }).toList();
  }

  double get _totalGram =>
      widget.inventory.ownedGifts.fold(0, (sum, g) => sum + g.priceGram);

  int get _totalStars =>
      widget.inventory.ownedGifts.fold(0, (sum, g) => sum + g.priceStars);

  void _sell(GiftItem gift, Currency currency) {
    widget.onSell(gift, currency);
    setState(() {
      _feedbackOk = true;
      _feedback = currency == Currency.gram
          ? 'Sold ${gift.name} for ${gift.priceGram.toStringAsFixed(3)} GRAM'
          : 'Sold ${gift.name} for ${gift.priceStars} Stars';
    });
  }

  @override
  Widget build(BuildContext context) {
    final gifts = widget.inventory.ownedGifts;
    final filtered = _filtered;
    final nftCount = gifts.where((g) => g.isUpgradeable).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF121422),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF9333EA), Color(0xFF4F46E5), Color(0xFF06B6D4)],
                    ),
                  ),
                  child: const Text('📦', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'INVENTORY',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${gifts.length} relics',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Estimated value',
                      style: TextStyle(color: Colors.white38, fontSize: 10),
                    ),
                    Text(
                      '${_totalGram.toStringAsFixed(2)} GRAM • $_totalStars ⭐',
                      style: const TextStyle(
                        color: Color(0xFFCCFF00),
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (_feedbackOk ? const Color(0xFF10B981) : const Color(0xFFF43F5E))
                    .withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                _feedback!,
                style: TextStyle(
                  color: _feedbackOk ? const Color(0xFF6EE7B7) : const Color(0xFFFDA4AF),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              _filterChip('All (${gifts.length})', _InventoryFilter.all),
              const SizedBox(width: 6),
              _filterChip('Gifts (${gifts.length})', _InventoryFilter.gifts),
              const SizedBox(width: 6),
              _filterChip('NFT ($nftCount)', _InventoryFilter.nft),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Search',
              hintStyle: const TextStyle(color: Colors.white30),
              prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 18),
              filled: true,
              fillColor: const Color(0xFF121422),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 48, color: Colors.white24),
                    const SizedBox(height: 12),
                    Text(
                      gifts.isEmpty ? 'No items yet' : 'No assets match',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: widget.onOpenShop,
                      child: const Text('Explore Shop'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...filtered.map((gift) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF131626),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: gift.isUpgradeable
                        ? const Color(0xFF22D3EE).withValues(alpha: 0.4)
                        : const Color(0xFFA855F7).withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () => widget.onGiftTap(gift),
                      child: Row(
                        children: [
                          GiftVisualWidget(
                            giftId: gift.giftId,
                            name: gift.name,
                            size: 56,
                            animateOnHover: true,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  gift.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  gift.isUpgradeable
                                      ? 'NFT • ${gift.sampleModelNames.isEmpty ? gift.editionNumber : gift.sampleModelNames.first}'
                                      : 'Standard gift • ${gift.editionNumber}',
                                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                                ),
                                Text(
                                  '${gift.priceStars} ⭐ • ${gift.priceGram.toStringAsFixed(3)} GRAM',
                                  style: const TextStyle(
                                    color: Color(0xFFFCD34D),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (gift.isUpgradeable)
                            const Text(
                              'NFT',
                              style: TextStyle(
                                color: Color(0xFF67E8F9),
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _sell(gift, Currency.stars),
                            child: Text('Sell +${gift.priceStars} ⭐'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _sell(gift, Currency.gram),
                            child: Text('Sell +${gift.priceGram.toStringAsFixed(3)} GRAM'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _filterChip(String label, _InventoryFilter value) {
    final active = _filter == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF7C3AED) : Colors.black.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? Colors.white : Colors.white60,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}