// inventory_test_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/providers/inventory/user_inventory.dart'; // your provider file

// Import your game screens
import 'package:terna/screens/games/plinko_game_screen.dart';
import 'package:terna/screens/games/tower_game_screen.dart';
import 'package:terna/screens/games/upgrade_game_screen.dart';
import 'package:terna/testing_dev/login_tg_win.dart';

class InventoryTestScreen extends ConsumerWidget {
  const InventoryTestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inventoryAsync = ref.watch(userInventoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory Test'),
        backgroundColor: const Color(0xFF0F172A),
      ),
      backgroundColor: const Color(0xFF0F172A),
      body: inventoryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.white))),
        data: (inventory) => _buildContent(context, ref, inventory),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, UserInventory inventory) {
    final notifier = ref.read(userInventoryProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Current balances
          _balanceCard(
            title: 'Gram Balance',
            value: inventory.gramBalance.toStringAsFixed(4),
            color: const Color(0xFF06B6D4),
          ),
          const SizedBox(height: 12),
          _balanceCard(
            title: 'Stars Balance',
            value: inventory.starsBalance.toString(),
            color: const Color(0xFFFBBF24),
          ),
          const SizedBox(height: 12),
          _balanceCard(
            title: 'Owned Gifts',
            value: inventory.ownedGifts.length.toString(),
            color: const Color(0xFFA3E635),
          ),

          const SizedBox(height: 24),
          const Text('Adjust Balances', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          // Quick adjust buttons
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _actionButton('+1 Gram', () => notifier.updateBalances(gramBalance: inventory.gramBalance + 1)),
              _actionButton('+5 Gram', () => notifier.updateBalances(gramBalance: inventory.gramBalance + 5)),
              _actionButton('+0.5 Gram', () => notifier.updateBalances(gramBalance: inventory.gramBalance + 0.5)),
              _actionButton('-1 Gram', () => notifier.updateBalances(gramBalance: (inventory.gramBalance - 1).clamp(0, double.infinity))),
              _actionButton('+10 Stars', () => notifier.updateBalances(starsBalance: inventory.starsBalance + 10)),
              _actionButton('+50 Stars', () => notifier.updateBalances(starsBalance: inventory.starsBalance + 50)),
              _actionButton('+100 Stars', () => notifier.updateBalances(starsBalance: inventory.starsBalance + 100)),
              _actionButton('-10 Stars', () => notifier.updateBalances(starsBalance: (inventory.starsBalance - 10).clamp(0, 999999))),
            ],
          ),

          const SizedBox(height: 16),
          // Set exact values
          _setExactRow(
            label: 'Set Gram',
            hint: 'e.g. 25.5',
            onSubmit: (val) {
              final parsed = double.tryParse(val);
              if (parsed != null) {
                notifier.updateBalances(gramBalance: parsed);
              }
            },
          ),
          const SizedBox(height: 8),
          _setExactRow(
            label: 'Set Stars',
            hint: 'e.g. 500',
            onSubmit: (val) {
              final parsed = int.tryParse(val);
              if (parsed != null) {
                notifier.updateBalances(starsBalance: parsed);
              }
            },
          ),

          const SizedBox(height: 24),
          const _TelegramLoginTestPanel(),

          const SizedBox(height: 24),
          const Text('Play Games', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () => notifier.setInventory(const UserInventory()),
            style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Reset Inventory to Zero'),
          ),

          const SizedBox(height: 16),
          if (inventory.ownedGifts.isNotEmpty) ...[
            const Text('Owned Gifts', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            ...inventory.ownedGifts.take(10).map(
                  (g) => ListTile(
                    dense: true,
                    title: Text(g.name, style: const TextStyle(color: Colors.white)),
                    subtitle: Text('ID: ${g.giftId} • ${g.priceStars} stars', style: const TextStyle(color: Colors.white54)),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Widget _balanceCard({required String title, required String value, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white70)),
          Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _actionButton(String label, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF334155),
        foregroundColor: Colors.white,
      ),
      child: Text(label),
    );
  }

  Widget _setExactRow({
    required String label,
    required String hint,
    required void Function(String) onSubmit,
  }) {
    final controller = TextEditingController();
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: label,
              labelStyle: const TextStyle(color: Colors.white54),
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white38),
              filled: true,
              fillColor: const Color(0xFF1E293B),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onSubmitted: onSubmit,
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.check, color: Colors.greenAccent),
          onPressed: () => onSubmit(controller.text),
        ),
      ],
    );
  }

  Widget _gameButton(BuildContext context, String label, Widget screen) {
    return ElevatedButton(
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => screen),
        );
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0EA5E9),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      child: Text(label),
    );
  }
}

class _TelegramLoginTestPanel extends StatefulWidget {
  const _TelegramLoginTestPanel();

  @override
  State<_TelegramLoginTestPanel> createState() => _TelegramLoginTestPanelState();
}

class _TelegramLoginTestPanelState extends State<_TelegramLoginTestPanel> {
  String _output = 'Press the button to run signInWithTelegramWindows().';
  bool _running = false;

  Future<void> _runTelegramLogin() async {
    setState(() {
      _running = true;
      _output = 'Running… (browser + loopback, up to ~2 min)\n';
    });
    debugPrint('[TG login test] started');
    try {
      final result = await signInWithTelegramWindows();
      if (!mounted) return;
      setState(() => _output = result);
      debugPrint('[TG login test] success: $result');
    } catch (e, st) {
      final message = 'Error: $e\n\n$st';
      if (!mounted) return;
      setState(() => _output = message);
      debugPrint('[TG login test] $message');
    } finally {
      if (mounted) {
        setState(() => _running = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Telegram Login (Windows)',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _running ? null : _runTelegramLogin,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF229ED9),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: Text(_running ? 'Waiting for login…' : 'Run signInWithTelegramWindows'),
        ),
        const SizedBox(height: 12),
        Container(
          height: 180,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF229ED9).withOpacity(0.4)),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              _output,
              style: const TextStyle(color: Colors.white70, fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}