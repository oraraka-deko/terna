import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:terna/models/tasks/task_models.dart';
import 'package:terna/providers/inventory/user_inventory.dart';
import 'package:terna/screens/games/cases_game_screen.dart';
import 'package:terna/screens/games/upgrade_game_screen.dart';
import 'package:terna/services/gift_shop/gift_shop_audio_service.dart';
import 'package:terna/services/tasks/local_tasks_repository.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  final _repo = LocalTasksRepository();
  TaskClaimState _state = const TaskClaimState();
  bool _loading = true;
  String? _claimingId;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final state = await _repo.load();
    if (!mounted) return;
    setState(() {
      _state = state;
      _loading = false;
    });
  }

  List<ArenaTask> _filter(bool Function(ArenaTask) test) =>
      LocalTasksRepository.catalog.where(test).toList();

  Future<void> _start(ArenaTask task) async {
    GiftShopAudioService.playTap();
    if (task.taskType == LiveTaskType.gameUpgradeSuccess) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const UpgradeGameScreen()),
      );
    } else if (task.taskType == LiveTaskType.gameCasesOpen) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CasesGameScreen()),
      );
    } else if (task.targetUrl.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Open ${task.targetUrl} then tap Claim')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(task.shareText.isEmpty ? task.description : task.shareText)),
      );
    }
    await _repo.markStarted(task.id);
    await _reload();
  }

  Future<void> _claim(ArenaTask task) async {
    if (_state.claimedIds.contains(task.id) || _claimingId != null) return;
    if (!_state.startedIds.contains(task.id) && !task.isGameTask) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Start the task first, then claim.')),
      );
      return;
    }
    setState(() => _claimingId = task.id);
    final inventory = ref.read(userInventoryProvider).value;
    if (inventory != null) {
      await ref.read(userInventoryProvider.notifier).setInventory(
            inventory.copyWith(
              starsBalance: inventory.starsBalance + task.rewardStars,
              gramBalance: double.parse(
                (inventory.gramBalance + task.rewardTon).toStringAsFixed(4),
              ),
            ),
          );
    }
    await _repo.markClaimed(task.id);
    GiftShopAudioService.playSuccess();
    await _reload();
    if (mounted) setState(() => _claimingId = null);
  }

  @override
  Widget build(BuildContext context) {
    final inventory = ref.watch(userInventoryProvider).value;
    return Scaffold(
      backgroundColor: const Color(0xFF090B14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090B14),
        title: const Text('Tasks'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1A1727), Color(0xFF121422), Color(0xFF0D101A)],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Text('⭐', style: TextStyle(fontSize: 22)),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'EARN STARS',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Complete missions and claim rewards into your in-app wallet',
                              style: TextStyle(color: Colors.white54, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${inventory?.starsBalance ?? 0} ⭐',
                        style: const TextStyle(
                          color: Color(0xFFFCD34D),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _section(
                  'Partner Channels & Sponsored Tasks',
                  _filter((t) =>
                      t.taskType == LiveTaskType.joinChannel ||
                      t.taskType == LiveTaskType.joinGroup ||
                      t.taskType == LiveTaskType.openApp),
                ),
                _section(
                  'Community Follow & Engagement Tasks',
                  _filter((t) =>
                      t.taskType == LiveTaskType.shareMessage ||
                      t.taskType == LiveTaskType.shareToStory),
                ),
                _section(
                  'Milestone Pass & Season Progress',
                  _filter((t) => t.isGameTask),
                ),
              ],
            ),
    );
  }

  Widget _section(String title, List<ArenaTask> tasks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4),
          child: Text(
            '$title (${tasks.length})',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        ...tasks.map(_taskCard),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _taskCard(ArenaTask task) {
    final claimed = _state.claimedIds.contains(task.id);
    final started = _state.startedIds.contains(task.id);
    return Opacity(
      opacity: claimed ? 0.6 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF121624),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(task.icon, style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          task.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (task.isDaily)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Daily',
                            style: TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Text(
                    task.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  Text(
                    '+${task.rewardStars} ⭐ Stars',
                    style: const TextStyle(
                      color: Color(0xFFFCD34D),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            if (claimed)
              const Text('Done', style: TextStyle(color: Colors.white38, fontWeight: FontWeight.w800))
            else if (task.isGameTask || started)
              TextButton(
                onPressed: _claimingId == task.id ? null : () => _claim(task),
                child: const Text('Claim'),
              )
            else
              TextButton(
                onPressed: () => _start(task),
                child: const Text('Start'),
              ),
            if (!claimed && task.isGameTask)
              TextButton(
                onPressed: () => _start(task),
                child: const Text('Play'),
              ),
          ],
        ),
      ),
    );
  }
}