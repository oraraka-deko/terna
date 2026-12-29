import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terna/models/inventory/user_inventory.dart';

import 'user_inventory_repository.dart';

class LocalUserInventoryRepository implements UserInventoryRepository {
  static const _key = 'user_inventory_v1';

  @override
  Future<UserInventory> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const UserInventory();
    return UserInventory.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> save(UserInventory inventory) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(inventory.toJson()));
  }
}

final userInventoryRepositoryProvider = Provider<UserInventoryRepository>((ref) {
  return LocalUserInventoryRepository(); // later swap to Remote...
});
///TODO
// class RemoteUserInventoryRepository implements UserInventoryRepository { ... }