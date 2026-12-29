import 'dart:math';
import 'package:terna/models/assets_type.dart';

import '../../models/plinko_game/plinko_models.dart';

class PlinkoGameRepository {
  /// FLAG: isPlaceholder marks simulated demo wallet balances

  static const int rows = 12; // 12 tiers = 13 landing buckets
  static const int bucketCount = 13;

  /// Generate deterministic binary path (0 = left, 1 = right) for 12 peg tiers
  List<int> generatePath() {
    final random = Random();
    return List.generate(rows, (_) => random.nextBool() ? 1 : 0);
  }

  
}

