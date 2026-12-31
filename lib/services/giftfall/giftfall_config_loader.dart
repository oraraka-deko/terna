import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:terna/core/game_ui_config.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';

class GiftfallLoadResult {
  final GiftfallConfig config;
  final GameUiConfig uiConfig;

  const GiftfallLoadResult({
    required this.config,
    required this.uiConfig,
  });
}

class GiftfallConfigLoader {
  static const assetPath = 'assets/giftfall/giftfall_symbols.json';

  static GiftfallLoadResult? _cached;

  static Future<GiftfallConfig> load() async {
    final result = await loadBundle();
    return result.config;
  }

  static Future<GiftfallLoadResult> loadBundle() async {
    if (_cached != null) return _cached!;
    final raw = await rootBundle.loadString(assetPath);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final published = GiftfallPublishedConfig.fromJson(json);
    _cached = GiftfallLoadResult(
      config: published.math,
      uiConfig: published.ui,
    );
    return _cached!;
  }
}
