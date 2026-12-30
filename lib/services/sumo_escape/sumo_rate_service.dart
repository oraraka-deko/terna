import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terna/models/sumo_escape/sumo_escape_models.dart';

class SumoRateService {
  static const _cacheKey = 'sumo_escape_gram_rate_cache_v1';

  Future<SumoRatesSnapshot> load(SumoAdminConfig config) async {
    final starRate = config.starRate;
    try {
      final res = await http
          .get(Uri.parse(config.tonGramEndpoint))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final gram = _parseGramUsd(res.body);
        if (gram != null && gram > 0) {
          await _cache(gram);
          return SumoRatesSnapshot(
            starRate: starRate,
            gramRate: gram,
            gramSource: 'ton-endpoint',
            fetchedAtIso: DateTime.now().toUtc().toIso8601String(),
          );
        }
      }
    } catch (_) {}

    final cached = await _readCache();
    return SumoRatesSnapshot(
      starRate: starRate,
      gramRate: cached ?? config.gramUsdFallback,
      gramSource: cached != null ? 'cache' : 'fallback',
      fetchedAtIso: DateTime.now().toUtc().toIso8601String(),
    );
  }

  double? _parseGramUsd(String body) {
    final json = jsonDecode(body);
    if (json is! Map) return null;
    final rates = json['rates'];
    if (rates is Map) {
      final ton = rates['TON'] ?? rates['ton'];
      if (ton is Map) {
        final prices = ton['prices'] ?? ton;
        if (prices is Map) {
          final usd = prices['USD'] ?? prices['usd'];
          if (usd is num) return usd.toDouble();
        }
      }
    }
    final fallback = json['usd'] ?? json['price'];
    if (fallback is num) return fallback.toDouble();
    return null;
  }

  Future<void> _cache(double gram) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_cacheKey, gram);
  }

  Future<double?> _readCache() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_cacheKey);
  }
}
