import 'package:shared_preferences/shared_preferences.dart';
import 'package:terna/models/sumo_escape/sumo_escape_models.dart';

class SumoConfigStore {
  static const _key = 'sumo_escape_admin_config_v1';

  Future<SumoAdminConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const SumoAdminConfig();
    try {
      final loaded = SumoAdminConfig.decode(raw);
      // Previous defaults ran the arena in slow motion on web.
      if (loaded.launchImpulse == 92 && loaded.minSpeedFloor == 28) {
        return loaded.copyWith(
          launchImpulse: 240,
          minSpeedFloor: 110,
          antiStallImpulse: 14,
        );
      }
      return loaded;
    } catch (_) {
      return const SumoAdminConfig();
    }
  }

  Future<void> save(SumoAdminConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, config.encode());
  }
}
