import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../models/daily_progress.dart';
import '../models/habit.dart';
import '../models/streak_stats.dart';

class ProgressSaveResult {
  final DailyProgress entry;
  final int xp;
  final int level;
  final String rank;
  final int xpIntoLevel;
  final int xpForNextLevel;
  final int currentStreak;
  final int shieldsRemaining;
  final int xpGained;
  final int oldLevel;
  final int newLevel;
  final String oldRank;
  final String newRank;

  const ProgressSaveResult({
    required this.entry,
    required this.xp,
    required this.level,
    required this.rank,
    required this.xpIntoLevel,
    required this.xpForNextLevel,
    required this.currentStreak,
    required this.shieldsRemaining,
    required this.xpGained,
    required this.oldLevel,
    required this.newLevel,
    required this.oldRank,
    required this.newRank,
  });

  factory ProgressSaveResult.fromJson(Map<String, dynamic> data) {
    final entryJson = (data['entry'] as Map<String, dynamic>?) ?? data;
    final level = data['level'] as int? ?? 1;
    final rank = data['rank'] as String? ?? 'E';
    return ProgressSaveResult(
      entry: DailyProgress.fromJson(entryJson),
      xp: data['xp'] as int? ?? 0,
      level: level,
      rank: rank,
      xpIntoLevel: data['xp_into_level'] as int? ?? 0,
      xpForNextLevel: data['xp_for_next_level'] as int? ?? 50,
      currentStreak: data['current_streak'] as int? ?? 0,
      shieldsRemaining: data['shields_remaining'] as int? ?? 0,
      xpGained: data['xp_gained'] as int? ?? 0,
      oldLevel: data['old_level'] as int? ?? level,
      newLevel: data['new_level'] as int? ?? level,
      oldRank: data['old_rank'] as String? ?? rank,
      newRank: data['new_rank'] as String? ?? rank,
    );
  }
}

class HabitsService {
  final ApiClient apiClient;

  HabitsService({required this.apiClient});

  Future<List<Habit>> listHabits({bool archived = false}) async {
    try {
      final response = await apiClient.dio.get(
        '/api/habits',
        queryParameters: archived ? {'archived': 'true'} : null,
      );
      final list = response.data as List<dynamic>;
      return list
          .map((item) => Habit.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      final message = e.response?.data?['error'] ?? 'Failed to load habits';
      throw Exception(message);
    }
  }

  Future<Habit> createHabit({
    required String name,
    String color = '#22D3EE',
    String icon = 'check',
    int schedule = 127,
    String habitType = 'boolean',
    int targetValue = 1,
    String unit = '',
    int xpReward = 10,
    String statType = 'VIT',
  }) async {
    try {
      final response = await apiClient.dio.post(
        '/api/habits',
        data: {
          'name': name,
          'color': color,
          'icon': icon,
          'schedule': schedule,
          'habit_type': habitType,
          'target_value': targetValue,
          'unit': unit,
          'xp_reward': xpReward,
          'stat_type': statType,
        },
      );
      return Habit.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final message = e.response?.data?['error'] ?? 'Failed to create habit';
      throw Exception(message);
    }
  }

  Future<Habit> updateHabit(
    String habitId, {
    String? name,
    String? color,
    String? icon,
    int? schedule,
    String? habitType,
    int? targetValue,
    String? unit,
    int? xpReward,
    String? statType,
  }) async {
    try {
      final response = await apiClient.dio.patch(
        '/api/habits/$habitId',
        data: {
          if (name != null) 'name': name,
          if (color != null) 'color': color,
          if (icon != null) 'icon': icon,
          if (schedule != null) 'schedule': schedule,
          if (habitType != null) 'habit_type': habitType,
          if (targetValue != null) 'target_value': targetValue,
          if (unit != null) 'unit': unit,
          if (xpReward != null) 'xp_reward': xpReward,
          if (statType != null) 'stat_type': statType,
        },
      );
      return Habit.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final message = e.response?.data?['error'] ?? 'Failed to update habit';
      throw Exception(message);
    }
  }

  Future<void> archiveHabit(String habitId) async {
    try {
      await apiClient.dio.delete('/api/habits/$habitId');
    } on DioException catch (e) {
      final message = e.response?.data?['error'] ?? 'Failed to archive habit';
      throw Exception(message);
    }
  }

  Future<DailyProgress?> getProgress(String date) async {
    try {
      final response = await apiClient.dio.get('/api/progress/$date');
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        return null;
      }
      final entryJson = (data['entry'] as Map<String, dynamic>?) ?? data;
      return DailyProgress.fromJson(entryJson);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      final message =
          e.response?.data?['error'] ?? 'Failed to load daily progress';
      throw Exception(message);
    }
  }

  Future<List<DailyProgress>> listProgressRange({
    required String from,
    required String to,
  }) async {
    try {
      final response = await apiClient.dio.get(
        '/api/progress',
        queryParameters: {'from': from, 'to': to},
      );
      final data = response.data;
      final List<dynamic> rawEntries;
      if (data is Map<String, dynamic>) {
        rawEntries = (data['entries'] as List<dynamic>?) ?? const [];
      } else if (data is List<dynamic>) {
        rawEntries = data;
      } else {
        rawEntries = const [];
      }
      return rawEntries
          .whereType<Map<String, dynamic>>()
          .map(DailyProgress.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<ProgressSaveResult> upsertProgressWithMeta({
    required String date,
    required List<String> completedHabitIds,
    Map<String, int>? habitLogs,
    required double learningHours,
    required String mood,
    int? energy,
    int? sleepQuality,
    double? weightKg,
    required String notes,
  }) async {
    try {
      final response = await apiClient.dio.put(
        '/api/progress/$date',
        data: {
          'completed_habit_ids': completedHabitIds,
          if (habitLogs != null) 'habit_logs': habitLogs,
          'learning_hours': learningHours,
          'mood': mood,
          if (energy != null) 'energy': energy,
          if (sleepQuality != null) 'sleep_quality': sleepQuality,
          if (weightKg != null) 'weight_kg': weightKg,
          'notes': notes,
        },
      );
      final data = response.data as Map<String, dynamic>;
      return ProgressSaveResult.fromJson(data);
    } on DioException catch (e) {
      final message =
          e.response?.data?['error'] ?? 'Failed to save daily progress';
      throw Exception(message);
    }
  }

  Future<DailyProgress> upsertProgress({
    required String date,
    required List<String> completedHabitIds,
    Map<String, int>? habitLogs,
    required double learningHours,
    required String mood,
    int? energy,
    int? sleepQuality,
    double? weightKg,
    required String notes,
  }) async {
    final res = await upsertProgressWithMeta(
      date: date,
      completedHabitIds: completedHabitIds,
      habitLogs: habitLogs,
      learningHours: learningHours,
      mood: mood,
      energy: energy,
      sleepQuality: sleepQuality,
      weightKg: weightKg,
      notes: notes,
    );
    return res.entry;
  }

  Future<StreakStats> getStats() async {
    try {
      final response = await apiClient.dio.get('/api/me/stats');
      final data = response.data as Map<String, dynamic>;
      // /api/me/stats returns {current_streak, shields_remaining} at the root;
      // fall back to nested ['streak'] if an older proxy wraps it.
      final Map<String, dynamic> payload = data.containsKey('current_streak')
          ? data
          : (data['streak'] as Map<String, dynamic>? ?? data);
      return StreakStats.fromJson(payload);
    } on DioException catch (e) {
      final message = e.response?.data?['error'] ?? 'Failed to load stats';
      throw Exception(message);
    }
  }
}
