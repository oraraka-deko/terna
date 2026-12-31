import 'package:flutter_test/flutter_test.dart';
import 'package:terna/core/game_ui_config.dart';
import 'package:terna/models/cases/cases_models.dart';
import 'package:terna/models/mines/mines_models.dart';
import 'package:terna/models/sumo_escape/sumo_escape_models.dart';
import 'package:terna/models/territory_game/territory_admin_config.dart';
import 'package:terna/models/tower_game/tower_game_models.dart';
import 'package:terna/models/upgrade_game/upgrade_admin_config.dart';
import 'package:terna/services/ball_escape/ball_escape_config.dart';

void main() {
  test('GameUiConfig.forGame returns titles for supported games', () {
    expect(GameUiConfig.forGame('mines').title, 'MINES ARENA');
    expect(GameUiConfig.forGame('tower').title, 'TOWER');
    expect(GameUiConfig.forGame('giftfall').title, 'GIFTFALL');
  });

  test('Mines RTP shortcut updates house edge', () {
    const cfg = MinesConfig();
    final next = cfg.withRtpTarget(97);
    expect(next.houseEdge, closeTo(0.03, 0.0001));
    expect(MinesConfig.fromJson(next.toJson()).houseEdge, next.houseEdge);
  });

  test('Upgrade and Tower RTP shortcuts round-trip', () {
    final upgrade = const UpgradeAdminConfig().withRtpTarget(96);
    expect(UpgradeAdminConfig.fromJson(upgrade.toJson()).houseEdge,
        upgrade.houseEdge);
    final tower = const TowerAdminConfig().withRtpTarget(94);
    expect(tower.multipliersByDifficulty['easy']!.first,
        isNot(const TowerAdminConfig().multipliersByDifficulty['easy']!.first));
  });

  test('Sumo and Territory rake follow target RTP', () {
    expect(const SumoAdminConfig().withRtpTarget(97).houseRakePercent, 3);
    expect(
      const TerritoryAdminConfig().withRtpTarget(98).houseRakePercent,
      2,
    );
  });

  test('Ball Escape config still exposes RTP shortcut', () {
    final next = BallEscapeConfig.defaults().withRtpPercent(rtpPercent: 94);
    expect(next.targetRtpPercent, 94);
  });

  test('CasePreset JSON round-trip and RTP weight shift', () {
    const preset = CasePreset(
      id: 't',
      name: 'Test',
      description: 'd',
      priceStars: 10,
      priceGram: 0.1,
      pool: [
        CaseDropItem(id: 'a', name: 'A', rarity: 'common', weight: 10),
        CaseDropItem(id: 'b', name: 'B', rarity: 'legendary', weight: 20),
      ],
    );
    final restored = CasePreset.fromJson(preset.toJson());
    expect(restored.pool.length, 2);
    final tuned = preset.withRtpTarget(80);
    expect(tuned.pool.last.weight, lessThan(preset.pool.last.weight));
  });
}
