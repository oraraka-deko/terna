enum LiveTaskType {
  shareMessage,
  joinGroup,
  joinChannel,
  openApp,
  shareToStory,
  gameAreaRounds,
  gameAreaWins,
  gameMinesWin,
  gamePlinkoBalls,
  gameUpgradeSuccess,
  gameRouletteRounds,
  gameRouletteWin,
  gameCasesOpen,
}

class ArenaTask {
  final String id;
  final String title;
  final String description;
  final LiveTaskType taskType;
  final String targetUrl;
  final String shareText;
  final int rewardStars;
  final double rewardTon;
  final bool isDaily;
  final String icon;

  const ArenaTask({
    required this.id,
    required this.title,
    required this.description,
    required this.taskType,
    this.targetUrl = '',
    this.shareText = '',
    this.rewardStars = 0,
    this.rewardTon = 0,
    this.isDaily = false,
    this.icon = '⭐',
  });

  bool get isGameTask =>
      taskType == LiveTaskType.gameAreaRounds ||
      taskType == LiveTaskType.gameAreaWins ||
      taskType == LiveTaskType.gameMinesWin ||
      taskType == LiveTaskType.gamePlinkoBalls ||
      taskType == LiveTaskType.gameUpgradeSuccess ||
      taskType == LiveTaskType.gameRouletteRounds ||
      taskType == LiveTaskType.gameRouletteWin ||
      taskType == LiveTaskType.gameCasesOpen;
}

class TaskClaimState {
  final Set<String> claimedIds;
  final Set<String> startedIds;
  final String dailyStamp;

  const TaskClaimState({
    this.claimedIds = const {},
    this.startedIds = const {},
    this.dailyStamp = '',
  });
}