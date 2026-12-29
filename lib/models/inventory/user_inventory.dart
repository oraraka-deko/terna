// user_inventory.dart
import 'dart:convert';
import 'package:terna/models/gifts/gift_item.dart';


class UserInventory {
  final int starsBalance;
  final double gramBalance; // or gramBalance if you want to unify names
  final List<GiftItem> ownedGifts;

  const UserInventory({
    this.starsBalance = 0,
    this.gramBalance = 0.0,
    this.ownedGifts = const [],
  });

  UserInventory copyWith({
    int? starsBalance,
    double? gramBalance,
    List<GiftItem>? ownedGifts,
  }) {
    return UserInventory(
      starsBalance: starsBalance ?? this.starsBalance,
      gramBalance: gramBalance ?? this.gramBalance,
      ownedGifts: ownedGifts ?? this.ownedGifts,
    );
  }

  Map<String, dynamic> toJson() => {
        'starsBalance': starsBalance,
        'gramBalance': gramBalance,
        'ownedGifts': ownedGifts.map((g) => g.toJson()).toList(),
      };

  factory UserInventory.fromJson(Map<String, dynamic> json) {
    return UserInventory(
      starsBalance: json['starsBalance'] as int? ?? 0,
      gramBalance: (json['gramBalance'] as num?)?.toDouble() ?? 0.0,
      ownedGifts: (json['ownedGifts'] as List?)
              ?.map((e) => GiftItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  String toJsonString() => jsonEncode(toJson());
  factory UserInventory.fromJsonString(String s) =>
      UserInventory.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
