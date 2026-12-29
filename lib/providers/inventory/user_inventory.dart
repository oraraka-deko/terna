// user_inventory_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/models/gifts/gift_item.dart';
import 'package:terna/models/inventory/user_inventory.dart';
import 'package:terna/services/user_inventory/local_user_inventory_repository.dart';
import 'package:terna/services/user_inventory/user_inventory_repository.dart';

final userInventoryRepositoryProvider = Provider<UserInventoryRepository>((ref) {
  ///TODO Switch this one line later to RemoteUserInventoryRepository()
  return LocalUserInventoryRepository();
});

final userInventoryProvider =
    AsyncNotifierProvider<UserInventoryNotifier, UserInventory>(
  UserInventoryNotifier.new,
);

class UserInventoryNotifier extends AsyncNotifier<UserInventory> {
  @override
  Future<UserInventory> build() async {
    final repo = ref.watch(userInventoryRepositoryProvider);
    return repo.load();
  }

  Future<void> setInventory(UserInventory newInventory) async {
    state = AsyncData(newInventory);
    final repo = ref.read(userInventoryRepositoryProvider);
    await repo.save(newInventory);
  }

Future<void> addStars(int amount) async {
    final current = state.value ?? const UserInventory();
    await setInventory(
      current.copyWith(starsBalance: current.starsBalance + amount),
    );
  }

  Future<void> addGift(GiftItem gift) async {
    final current = state.value ?? const UserInventory();
    await setInventory(
      current.copyWith(ownedGifts: [...current.ownedGifts, gift]),
    );
  }

  Future<void> updateBalances({
    int? starsBalance,
    double? gramBalance,
    List<GiftItem>? ownedGifts,
  }) async {
    final current = state.value ?? const UserInventory();
    await setInventory(
      current.copyWith(
        starsBalance: starsBalance ?? current.starsBalance,
        gramBalance: gramBalance ?? current.gramBalance,
        ownedGifts: ownedGifts ?? current.ownedGifts,
      ),
    );
  }


  // add more helpers as needed (removeGift, updateGram, etc.)
}