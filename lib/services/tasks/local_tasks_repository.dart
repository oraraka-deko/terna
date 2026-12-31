import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:terna/models/tasks/task_models.dart';

class LocalTasksRepository {
  static const _claimedKey = 'terna_tasks_claimed_v1';
  static const _startedKey = 'terna_tasks_started_v1';
  static const _dailyKey = 'terna_tasks_daily_stamp_v1';

  static const List<ArenaTask> catalog = [
    ArenaTask(
      id: 'task_share_friends',
      title: 'Share Telegram Mini-App',
      description: 'Share Arena Mini App with your friends or groups',
      taskType: LiveTaskType.shareMessage,
      shareText:
          'Join me in Area PvP on Telegram! Claim bonus stars and play 2D territory slicing matches!',
      rewardStars: 25,
      isDaily: true,
      icon: '📢',
    ),
    ArenaTask(
      id: 'task_join_channel',
      title: 'Join Official Telegram Channel',
      description: 'Subscribe to the announcements channel for instant drop alerts',
      taskType: LiveTaskType.joinChannel,
      targetUrl: 'https://t.me/ArenaPvPOfficial',
      rewardStars: 50,
      icon: '🚀',
    ),
    ArenaTask(
      id: 'task_join_group',
      title: 'Join Community Discussion Group',
      description: 'Join our official player chat to meet other gladiators',
      taskType: LiveTaskType.joinGroup,
      targetUrl: 'https://t.me/ArenaPvPChat',
      rewardStars: 50,
      icon: '💬',
    ),
    ArenaTask(
      id: 'task_daily_checkin',
      title: 'Daily Mini-App Check-in',
      description: 'Open the app daily to collect your daily Stars bonus',
      taskType: LiveTaskType.openApp,
      rewardStars: 15,
      isDaily: true,
      icon: '⭐',
    ),
    ArenaTask(
      id: 'task_upgrade_success',
      title: 'Win an Upgrade Spin',
      description: 'Open Upgrade and complete a successful upgrade',
      taskType: LiveTaskType.gameUpgradeSuccess,
      rewardStars: 20,
      isDaily: true,
      icon: '✨',
    ),
    ArenaTask(
      id: 'task_cases_open',
      title: 'Open a Gift Case',
      description: 'Unbox any case from the Cases app',
      taskType: LiveTaskType.gameCasesOpen,
      rewardStars: 15,
      isDaily: true,
      icon: '📦',
    ),
  ];

  String _todayStamp() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<TaskClaimState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayStamp();
    final storedDay = prefs.getString(_dailyKey) ?? '';
    var claimed = (jsonDecode(prefs.getString(_claimedKey) ?? '[]') as List)
        .map((e) => e.toString())
        .toSet();
    var started = (jsonDecode(prefs.getString(_startedKey) ?? '[]') as List)
        .map((e) => e.toString())
        .toSet();

    if (storedDay != today) {
      claimed.removeWhere(
        (id) => catalog.any((t) => t.id == id && t.isDaily),
      );
      started.removeWhere(
        (id) => catalog.any((t) => t.id == id && t.isDaily),
      );
      await prefs.setString(_dailyKey, today);
      await prefs.setString(_claimedKey, jsonEncode(claimed.toList()));
      await prefs.setString(_startedKey, jsonEncode(started.toList()));
    }

    return TaskClaimState(
      claimedIds: claimed,
      startedIds: started,
      dailyStamp: today,
    );
  }

  Future<void> markStarted(String taskId) async {
    final state = await load();
    final next = {...state.startedIds, taskId};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_startedKey, jsonEncode(next.toList()));
  }

  Future<void> markClaimed(String taskId) async {
    final state = await load();
    final next = {...state.claimedIds, taskId};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claimedKey, jsonEncode(next.toList()));
  }
}