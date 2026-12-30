import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';

class GiftfallConfigLoader {
  static const assetPath = 'assets/giftfall/giftfall_symbols.json';

  static GiftfallConfig? _cached;

  static Future<GiftfallConfig> load() async {
    if (_cached != null) return _cached!;
    final raw = await rootBundle.loadString(assetPath);
    _cached = GiftfallConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    return _cached!;
  }
}
