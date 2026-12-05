import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../widgets/week_consistency_strip.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/daily_progress.dart';
import '../models/habit.dart';
import '../models/streak_stats.dart';
import '../services/habits_service.dart';

final habitsServiceProvider = Provider<HabitsService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return HabitsService(apiClient: apiClient);
});

class HabitsState {
  final bool isLoading;
  final List<Habit> habits;
  final DailyProgress todayProgress;
  final Map<String, DailyProgress> weekProgressByDate;
  final StreakStats streakStats;
  final String? errorMessage;
  final bool isSavingProgress;

  const HabitsState({
    required this.isLoading,
    required this.habits,
    required this.todayProgress,
    this.weekProgressByDate = const {},
    required this.streakStats,
    this.errorMessage,
    required this.isSavingProgress,
  });

  factory HabitsState.initial() {
    final now = DateTime.now();
    final dateStr = formatHabitDate(now);
    return HabitsState(
      isLoading: true,
      habits: const [],
      todayProgress: DailyProgress.empty(dateStr),
      weekProgressByDate: const {},
      streakStats: StreakStats.initial(),
      errorMessage: null,
      isSavingProgress: false,
    );
  }

  static String formatHabitDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  /// Builds the current Monday–Sunday consistency entries using real
  /// [weekProgressByDate] and [todayProgress] data.
  List<WeekDayEntry> buildCurrentWeekEntries({
    DateTime? nowOverride,
    bool todayQuestCompleted = false,
  }) {
    const shortLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const dayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayStr = formatHabitDate(today);
    final monday = today.subtract(Duration(days: today.weekday - 1));

    return List.generate(7, (index) {
      final date = monday.add(Duration(days: index));
      final dateStr = formatHabitDate(date);
      final isToday = dateStr == todayStr;
      final isFuture = date.isAfter(today);
      final dayProgress =
          weekProgressByDate[dateStr] ?? (isToday ? todayProgress : null);
      final hasHabitCompletion =
          dayProgress?.completedHabitIds.isNotEmpty ?? false;
      final isDone = hasHabitCompletion || (isToday && todayQuestCompleted);

      final WeekDayStatus status;
      if (isFuture) {
        status = WeekDayStatus.future;
      } else if (isToday) {
        status = isDone ? WeekDayStatus.done : WeekDayStatus.today;
      } else {
        status = isDone ? WeekDayStatus.done : WeekDayStatus.missed;
      }

      return WeekDayEntry(
        label: shortLabels[index],
        semanticName: dayNames[index],
        status: status,
        isToday: isToday,
      );
    });
  }

  HabitsState copyWith({
    bool? isLoading,
    List<Habit>? habits,
    DailyProgress? todayProgress,
    Map<String, DailyProgress>? weekProgressByDate,
    StreakStats? streakStats,
    String? errorMessage,
    bool? isSavingProgress,
  }) {
    return HabitsState(
      isLoading: isLoading ?? this.isLoading,
      habits: habits ?? this.habits,
      todayProgress: todayProgress ?? this.todayProgress,
      weekProgressByDate: weekProgressByDate ?? this.weekProgressByDate,
      streakStats: streakStats ?? this.streakStats,
      errorMessage: errorMessage,
      isSavingProgress: isSavingProgress ?? this.isSavingProgress,
    );
  }
}

class HabitsNotifier extends StateNotifier<HabitsState> {
  final HabitsService _service;

  HabitsNotifier(this._service) : super(HabitsState.initial()) {
    loadTodayData();
  }

  String _formatDate(DateTime d) => HabitsState.formatHabitDate(d);

  Future<void> loadTodayData() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final now = DateTime.now();
    final todayStr = _formatDate(now);
    final weekFromStr = _formatDate(now.subtract(const Duration(days: 6)));

    try {
      final habitsFuture = _service.listHabits();
      final progressFuture = _service.getProgress(todayStr);
      final rangeFuture =
          _service.listProgressRange(from: weekFromStr, to: todayStr);
      final statsFuture = _service.getStats();

      final results = await Future.wait([
        habitsFuture,
        progressFuture,
        rangeFuture,
        statsFuture,
      ]);
      if (!mounted) return;
      final habits = results[0] as List<Habit>;
      final progress =
          results[1] as DailyProgress? ?? DailyProgress.empty(todayStr);
      final range = results[2] as List<DailyProgress>;
      final stats = results[3] as StreakStats;

      final weekMap = <String, DailyProgress>{
        for (final entry in range) entry.date: entry,
      };
      if (progress.id.isNotEmpty || progress.completedHabitIds.isNotEmpty) {
        weekMap[todayStr] = progress;
      }

      state = state.copyWith(
        isLoading: false,
        habits: habits,
        todayProgress: progress,
        weekProgressByDate: weekMap,
        streakStats: stats,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> toggleHabit(String habitId) async {
    final currentIds = List<String>.from(state.todayProgress.completedHabitIds);
    if (currentIds.contains(habitId)) {
      currentIds.remove(habitId);
    } else {
      currentIds.add(habitId);
    }

    final updated = state.todayProgress.copyWith(completedHabitIds: currentIds);
    final updatedWeekMap = Map<String, DailyProgress>.from(
      state.weekProgressByDate,
    )..[updated.date] = updated;
    state = state.copyWith(
      todayProgress: updated,
      weekProgressByDate: updatedWeekMap,
    );
    await _saveProgress(updated);
  }

  Future<bool> saveDailyReflection({
    required double learningHours,
    required String mood,
    required String notes,
  }) async {
    final updated = state.todayProgress.copyWith(
      learningHours: learningHours,
      mood: mood,
      notes: notes,
    );
    state = state.copyWith(todayProgress: updated);
    await _saveProgress(updated);
    return state.errorMessage == null;
  }

  Future<void> updateLearningHours(double hours) async {
    final updated = state.todayProgress.copyWith(learningHours: hours);
    state = state.copyWith(todayProgress: updated);
    await _saveProgress(updated);
  }

  Future<void> updateMood(String mood) async {
    final updated = state.todayProgress.copyWith(mood: mood);
    state = state.copyWith(todayProgress: updated);
    await _saveProgress(updated);
  }

  Future<void> updateNotes(String notes) async {
    final updated = state.todayProgress.copyWith(notes: notes);
    state = state.copyWith(todayProgress: updated);
    await _saveProgress(updated);
  }

  Future<void> _saveProgress(DailyProgress progress) async {
    state = state.copyWith(isSavingProgress: true);
    try {
      final saved = await _service.upsertProgress(
        date: progress.date,
        completedHabitIds: progress.completedHabitIds,
        learningHours: progress.learningHours,
        mood: progress.mood,
        notes: progress.notes,
      );
      final stats = await _service.getStats();
      if (!mounted) return;
      final updatedWeekMap = Map<String, DailyProgress>.from(
        state.weekProgressByDate,
      )..[saved.date] = saved;
      state = state.copyWith(
        isSavingProgress: false,
        todayProgress: saved,
        weekProgressByDate: updatedWeekMap,
        streakStats: stats,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isSavingProgress: false, errorMessage: e.toString());
    }
  }

  Future<bool> createHabit(
    String name, {
    String color = '#22D3EE',
    String icon = 'check',
  }) async {
    try {
      final newHabit =
          await _service.createHabit(name: name, color: color, icon: icon);
      state = state.copyWith(habits: [...state.habits, newHabit]);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> archiveHabit(String habitId) async {
    try {
      await _service.archiveHabit(habitId);
      final updated = state.habits.where((h) => h.id != habitId).toList();
      state = state.copyWith(habits: updated);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }
}

final habitsNotifierProvider =
    StateNotifierProvider<HabitsNotifier, HabitsState>((ref) {
  final service = ref.watch(habitsServiceProvider);
  return HabitsNotifier(service);
});
