import 'package:terna/models/gift_shop/lucky_buy_models.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/services/gift_shop/lucky_buy_engine.dart';

/// Local-only lucky-buy spins (no remote API).
class LuckyBuyRepository {
  Future<LuckyBuySpinResult> spin({
    required UserInventory inventory,
    required LuckyBuySpinRequest request,
  }) {
    return Future.value(
      LuckyBuyEngine.spin(inventory: inventory, request: request),
    );
  }
}