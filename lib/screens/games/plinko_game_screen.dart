import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/providers/inventory/user_inventory.dart';
import '../../features/plinko_game/view_models/plinko_game_view_model.dart';
import '../../services/haptic.dart';
import '../../services/plinko_game/plinko_game_repository.dart';
import '../../widgets/plinko_game/plinko_bet_controls_widget.dart';
import '../../widgets/plinko_game/plinko_board_widget.dart';
import '../../widgets/plinko_game/plinko_drop_button.dart';
import '../../widgets/plinko_game/plinko_header_bar.dart';
import '../../widgets/plinko_game/plinko_history_strip.dart';

/// Full Plinko Game Screen ported from PlinkoGame.tsx.
/// Follows responsive layout and clean MVVM architecture.
class PlinkoGameScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const PlinkoGameScreen({super.key, this.onBack});

  @override
  ConsumerState<PlinkoGameScreen> createState() => _PlinkoGameScreenState();
}

class _PlinkoGameScreenState extends ConsumerState<PlinkoGameScreen>
    with SingleTickerProviderStateMixin {
  PlinkoGameViewModel? _viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initViewModel());
  }

  void _initViewModel() {
    final inv = ref.read(userInventoryProvider).value ?? const UserInventory();

    _viewModel = PlinkoGameViewModel(
      repository: PlinkoGameRepository(),
      vsync: this,
      inventory: inv,
      onInventoryChanged: (updated) {
        ref.read(userInventoryProvider.notifier).setInventory(updated);
      },
    );
    setState(() {});
  }

  @override
  void dispose() {
    _viewModel!?.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(userInventoryProvider);

    if (_viewModel! == null || inventoryAsync.isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF060812),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF060812),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth;
            final contentWidth = availableWidth > 440.0 ? 440.0 : availableWidth;

            return Center(
              child: SizedBox(
                width: contentWidth,
                child: ListenableBuilder(
                  listenable: _viewModel!,
                  builder: (context, _) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Top Header Bar (Back button, Currency switch, Risk selector)
                          PlinkoHeaderBar(
                            viewModel: _viewModel!,
                            onBack: _handleBack,
                          ),

                          const SizedBox(height: 10),

                          // 2. Recent Multipliers History Strip
                          if (_viewModel!.recentMultipliers.isNotEmpty) ...[
                            PlinkoHistoryStrip(
                              recentMultipliers: _viewModel!.recentMultipliers,
                            ),
                            const SizedBox(height: 10),
                          ],

                          // 3. Main Pinboard Frame & Canvas
                          PlinkoBoardWidget(viewModel: _viewModel!),

                          const SizedBox(height: 12),

                          // 4. Betting & Presets Controls Panel
                          PlinkoBetControlsWidget(viewModel: _viewModel!),

                          const SizedBox(height: 12),

                          // 5. Drop Ball Action Button
                          PlinkoDropButton(viewModel: _viewModel!),

                          const SizedBox(height: 24),
                        ],
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

