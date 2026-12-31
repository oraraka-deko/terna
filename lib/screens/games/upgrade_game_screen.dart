import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/models/assets_type.dart';
import 'package:terna/models/gifts/gift_item.dart';
import 'package:terna/providers/inventory/user_inventory.dart';
import '../../features/upgrade_game/view_models/upgrade_game_view_model.dart';
import '../../services/upgrade_game/upgrade_gifts_repository.dart';
import '../../widgets/upgrade_game/asset_selector_modal.dart';
import '../../widgets/upgrade_game/bet_summary_card.dart';
import '../../widgets/upgrade_game/spin_outcome_banner.dart';
import '../../widgets/upgrade_game/target_gift_card.dart';
import '../../widgets/upgrade_game/target_gift_picker_modal.dart';
import '../../widgets/upgrade_game/upgrade_action_buttons.dart';
import '../../widgets/upgrade_game/upgrade_wheel_widget.dart';

/// Full Upgrade Game Screen ported from UpgradeGame.tsx.
/// Adapts responsively across mobile, web, and desktop windows.
class UpgradeGameScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  /// When opened from Gift Shop, pre-select this catalog gift as upgrade target.
  final GiftItem? initialTargetGift;

  const UpgradeGameScreen({
    super.key,
    this.onBack,
    this.initialTargetGift,
  });

  @override
  ConsumerState<UpgradeGameScreen> createState() => _UpgradeGameScreenState();
}

class _UpgradeGameScreenState extends ConsumerState<UpgradeGameScreen>
    with SingleTickerProviderStateMixin {
  UpgradeGameViewModel? _viewModel;
  bool _viewModelInitialized = false;

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _ensureViewModel() {
    if (_viewModelInitialized) return;

    final inv = ref.read(userInventoryProvider).requireValue;
    _viewModel = UpgradeGameViewModel(
      repository: UpgradeGiftsRepository(),
      vsync: this,
      inventory: inv,
      initialTargetGift: widget.initialTargetGift,
      onInventoryChanged: (updated) {
        ref.read(userInventoryProvider.notifier).setInventory(updated);
      },
    );
    _viewModel!.initialize();
    _viewModelInitialized = true;
  }

  @override
  Widget build(BuildContext context) {
    final inventoryState = ref.watch(userInventoryProvider);

    if (inventoryState.hasError) {
      return Scaffold(
        backgroundColor: const Color(0xFF090B11),
        body: Center(
          child: Text(
            'Unable to load inventory: ${inventoryState.error}',
            style: const TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    if (!inventoryState.hasValue) {
      return const Scaffold(
        backgroundColor: Color(0xFF090B11),
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFA3E635)),
          ),
        ),
      );
    }

    _ensureViewModel();
    final viewModel = _viewModel!;

    return Scaffold(
      backgroundColor: const Color(0xFF090B11),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth;
            final contentWidth = availableWidth > 440.0 ? 440.0 : availableWidth;
            final wheelDiameter = contentWidth < 340 ? (contentWidth - 40) : 280.0;

            return Center(
              child: SizedBox(
                width: contentWidth,
                child: ListenableBuilder(
                  listenable: viewModel,
                  builder: (context, _) {
                    if (viewModel.isLoading) {
                      return const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFA3E635)),
                        ),
                      );
                    }

                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTopHeader(viewModel),

                          const SizedBox(height: 10),

                          UpgradeWheelWidget(
                            viewModel: viewModel,
                            size: wheelDiameter,
                            onOpenTargetPicker: () {
                              TargetGiftPickerModal.show(context, viewModel);
                            },
                          ),

                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: BetSummaryCard(
                                  viewModel: viewModel,
                                  onTap: () {
                                    AssetSelectorModal.show(context, viewModel);
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TargetGiftCard(
                                  viewModel: viewModel,
                                  onTap: () {
                                    TargetGiftPickerModal.show(context, viewModel);
                                  },
                                ),
                              ),
                            ],
                          ),

                          if (!viewModel.isValidTarget && viewModel.totalBetValue > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  'Target must be at least ${viewModel.minMultiplier}x your bet value (currently ${viewModel.targetRatio}x). Choose a higher target or reduce bet.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFFFCD34D),
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),

                          const SizedBox(height: 12),

                          UpgradeActionButtons(viewModel: viewModel),

                          if (viewModel.lastResult != null)
                            SpinOutcomeBanner(result: viewModel.lastResult!),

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

  Widget _buildTopHeader(UpgradeGameViewModel viewModel) {
    final isTon = viewModel.currency == Currency.gram;
    final currentBal = isTon
        ? viewModel.inventory.gramBalance.toStringAsFixed(2)
        : viewModel.inventory.starsBalance.toString();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: viewModel.isSpinning ? null : _handleBack,
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'Back',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: viewModel.isSpinning
                ? null
                : () {
                    viewModel.setCurrency(
                      isTon ? Currency.stars : Currency.gram,
                    );
                  },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF112338),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF06B6D4).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Text(isTon ? '💎' : '⭐', style: const TextStyle(fontSize: 12)),
                  const SizedBox(width: 5),
                  Text(
                    currentBal,
                    style: const TextStyle(
                      color: Color(0xFF67E8F9),
                      fontSize: 12,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}