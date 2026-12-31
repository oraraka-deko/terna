import 'package:shared_preferences/shared_preferences.dart';

class CasesDailyStore {
  static const _key = 'terna_cases_daily_claim_v1';

  Future<bool> claimedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getInt(_key);
    if (raw == null) return false;
    final claimed = DateTime.fromMillisecondsSinceEpoch(raw);
    final now = DateTime.now();
    return claimed.year == now.year &&
        claimed.month == now.month &&
        claimed.day == now.day;
  }

  Future<DateTime> nextResetAt() async {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1);
  }

  Future<void> markClaimed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, DateTime.now().millisecondsSinceEpoch);
  }
}