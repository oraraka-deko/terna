/// Admin-configurable UI screen settings (matches the Telegram mini-app style).
class GameUiConfig {
  final String title;
  final String subtitle;
  final int primaryColorHex;
  final int accentColorHex;
  final bool showRtpBadge;
  final double displayRtpPercent;
  final bool showLiveReplays;
  final bool showBuyBonus;
  final bool showBonusBoost;
  final bool showTurbo;
  final String replayButtonLabel;

  const GameUiConfig({
    this.title = 'GIFTFALL',
    this.subtitle = '6x5 scatter-pays',
    this.primaryColorHex = 0xFF4ADE80,
    this.accentColorHex = 0xFFFBBF24,
    this.showRtpBadge = true,
    this.displayRtpPercent = 96.5,
    this.showLiveReplays = true,
    this.showBuyBonus = true,
    this.showBonusBoost = true,
    this.showTurbo = true,
    this.replayButtonLabel = 'REPLAY',
  });

  factory GameUiConfig.fromJson(Map<String, dynamic>? json) {
    const d = GameUiConfig();
    if (json == null) return d;
    return GameUiConfig(
      title: json['title'] as String? ?? d.title,
      subtitle: json['subtitle'] as String? ?? d.subtitle,
      primaryColorHex:
          (json['primaryColorHex'] as num?)?.toInt() ?? d.primaryColorHex,
      accentColorHex:
          (json['accentColorHex'] as num?)?.toInt() ?? d.accentColorHex,
      showRtpBadge: json['showRtpBadge'] as bool? ?? d.showRtpBadge,
      displayRtpPercent:
          (json['displayRtpPercent'] as num?)?.toDouble() ?? d.displayRtpPercent,
      showLiveReplays: json['showLiveReplays'] as bool? ?? d.showLiveReplays,
      showBuyBonus: json['showBuyBonus'] as bool? ?? d.showBuyBonus,
      showBonusBoost: json['showBonusBoost'] as bool? ?? d.showBonusBoost,
      showTurbo: json['showTurbo'] as bool? ?? d.showTurbo,
      replayButtonLabel:
          json['replayButtonLabel'] as String? ?? d.replayButtonLabel,
    );
  }

  factory GameUiConfig.forGame(String gameId) {
    switch (gameId) {
      case 'ball_escape':
        return const GameUiConfig(
          title: 'BALL ESCAPE',
          subtitle: 'Ring bounce multiplier',
          primaryColorHex: 0xFF60A5FA,
          accentColorHex: 0xFF38BDF8,
          displayRtpPercent: 95.0,
          showBuyBonus: false,
          showBonusBoost: false,
          showTurbo: false,
        );
      case 'sumo_escape':
        return const GameUiConfig(
          title: 'SUMO ESCAPE',
          subtitle: 'Last ball in the ring',
          primaryColorHex: 0xFFF97316,
          accentColorHex: 0xFFFBBF24,
          displayRtpPercent: 100.0,
          showBuyBonus: false,
          showBonusBoost: false,
          showTurbo: false,
        );
      case 'mines':
        return const GameUiConfig(
          title: 'MINES ARENA',
          subtitle: 'Reveal gems, avoid bombs',
          primaryColorHex: 0xFFFFD700,
          accentColorHex: 0xFF00E5FF,
          displayRtpPercent: 95.0,
          showBuyBonus: false,
          showBonusBoost: false,
          showTurbo: false,
        );
      case 'upgrade':
        return const GameUiConfig(
          title: 'UPGRADE',
          subtitle: 'Gift upgrade wheel',
          primaryColorHex: 0xFFA855F7,
          accentColorHex: 0xFFFBBF24,
          displayRtpPercent: 95.0,
          showBuyBonus: false,
          showBonusBoost: false,
          showTurbo: false,
        );
      case 'tower':
        return const GameUiConfig(
          title: 'TOWER',
          subtitle: 'Climb without hitting traps',
          primaryColorHex: 0xFF38BDF8,
          accentColorHex: 0xFFFBBF24,
          displayRtpPercent: 96.0,
          showBuyBonus: false,
          showBonusBoost: false,
          showTurbo: false,
        );
      case 'territory':
        return const GameUiConfig(
          title: 'Territory Jackpot',
          subtitle: 'PvP',
          primaryColorHex: 0xFF2DD4BF,
          accentColorHex: 0xFFFBBF24,
          displayRtpPercent: 100.0,
          showBuyBonus: false,
          showBonusBoost: false,
          showTurbo: false,
        );
      case 'cases':
        return const GameUiConfig(
          title: 'CASES',
          subtitle: 'Open a case reel',
          primaryColorHex: 0xFFA855F7,
          accentColorHex: 0xFFFBBF24,
          displayRtpPercent: 92.0,
          showBuyBonus: false,
          showBonusBoost: false,
          showTurbo: true,
        );
      case 'giftfall':
      default:
        return const GameUiConfig();
    }
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'subtitle': subtitle,
        'primaryColorHex': primaryColorHex,
        'accentColorHex': accentColorHex,
        'showRtpBadge': showRtpBadge,
        'displayRtpPercent': displayRtpPercent,
        'showLiveReplays': showLiveReplays,
        'showBuyBonus': showBuyBonus,
        'showBonusBoost': showBonusBoost,
        'showTurbo': showTurbo,
        'replayButtonLabel': replayButtonLabel,
      };
}
