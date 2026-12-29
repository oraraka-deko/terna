import 'package:terna/models/inventory/user_inventory.dart';

abstract class UserInventoryRepository {
  Future<UserInventory> load();
  Future<void> save(UserInventory inventory);
}