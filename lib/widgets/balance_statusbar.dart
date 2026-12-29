
import 'package:flutter/material.dart';
import 'package:terna/models/inventory/user_inventory.dart';

class InventoryStatus extends StatelessWidget {
  final UserInventory inv;

  const InventoryStatus({
    super.key,
    required this.inv,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: Colors.lightBlueAccent,
            size: 15,
          ),
          const SizedBox(width: 5),
          Text(
            '${inv.gramBalance.toStringAsFixed(2)}  💎',
            style: const TextStyle(
              fontSize: 11,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 1,
            height: 14,
            color: Colors.white24,
          ),
          const SizedBox(width: 10),
          // const Icon(
          //   Icons.star_rounded,
          //   color: Colors.amber,
          //   size: 16,
          // ),
          const SizedBox(width: 3),
          Text(
            '⭐ ${inv.starsBalance}',
            style: const TextStyle(
              fontSize: 11,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
