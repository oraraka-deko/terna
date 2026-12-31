import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/providers/inventory/user_inventory.dart';
import 'package:terna/screens/gift_shop/gift_shop_screen.dart';
import 'package:terna/widgets/upgrade_game/gift_visual_widget.dart';

class ArenaProfileScreen extends ConsumerStatefulWidget {
  const ArenaProfileScreen({super.key});

  @override
  ConsumerState<ArenaProfileScreen> createState() => _ArenaProfileScreenState();
}

class _ArenaProfileScreenState extends ConsumerState<ArenaProfileScreen> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final inventory = ref.watch(userInventoryProvider).value;
    final stars = inventory?.starsBalance ?? 0;
    final gram = inventory?.gramBalance ?? 0;
    final gifts = inventory?.ownedGifts ?? const [];
    final isPro = gram >= 50 || stars >= 50000;
    const referral = 'https://t.me/share/url?url=terna-arena&text=Join%20Terna%20Arena';

    return Scaffold(
      backgroundColor: const Color(0xFF090B14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090B14),
        title: const Text('Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF181C2E), Color(0xFF0F121D)],
              ),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0xFF7C3AED),
                  child: Text('A', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Arena Player',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        isPro ? 'PRO STATUS UNLOCKED' : 'STANDARD PLAYER',
                        style: TextStyle(
                          color: isPro ? const Color(0xFFFBBF24) : Colors.white54,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF131626),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF06B6D4).withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'IN-APP BALANCE',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _balanceTile('GRAM', '${gram.toStringAsFixed(3)} 💎', const Color(0xFF67E8F9))),
                    const SizedBox(width: 8),
                    Expanded(child: _balanceTile('Stars', '$stars ⭐', const Color(0xFFFBBF24))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await ref.read(userInventoryProvider.notifier).addStars(100);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Local demo deposit: +100 Stars')),
                            );
                          }
                        },
                        child: const Text('Deposit'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Withdraw stays local until wallet backend is wired.')),
                          );
                        },
                        child: const Text('Withdraw'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF121422),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'INVENTORY',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const GiftShopScreen()),
                        );
                      },
                      child: const Text('Open Shop'),
                    ),
                  ],
                ),
                Text(
                  '${gifts.length} gifts owned',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 72,
                  child: gifts.isEmpty
                      ? const Center(
                          child: Text('No gifts yet', style: TextStyle(color: Colors.white38)),
                        )
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: gifts.length.clamp(0, 12),
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final gift = gifts[index];
                            return GiftVisualWidget(
                              giftId: gift.giftId,
                              name: gift.name,
                              size: 64,
                              animateOnHover: true,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFF59E0B).withValues(alpha: 0.1),
                  const Color(0xFF131626),
                  const Color(0xFF06B6D4).withValues(alpha: 0.1),
                ],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WEEKLY 10% RAKEBACK',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                ),
                SizedBox(height: 4),
                Text(
                  'Local preview: 10% cash back on net losses. Claim stays at 0 until activity tracking is persisted.',
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF121422),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'REFERRAL PROGRAM',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Invite friends and earn Stars locally after they join.',
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await Clipboard.setData(const ClipboardData(text: referral));
                          setState(() => _copied = true);
                          Future<void>.delayed(const Duration(seconds: 2), () {
                            if (mounted) setState(() => _copied = false);
                          });
                        },
                        child: Text(_copied ? 'Copied' : 'Copy'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Share link copied for local testing.')),
                          );
                        },
                        child: const Text('Share'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}