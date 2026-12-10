import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../widgets/week_consistency_strip.dart';
import '../../auth/providers/auth_provider.dart';
import '../../system/providers/xp_feedback_provider.dart';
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
  final Map<String, DailyProgress> historyByDate;
  final StreakStats streakStats;
  final String? errorMessage;
  final bool isSavingProgress;

  const HabitsState({
    required this.isLoading,
    required this.habits,
    required this.todayProgress,
    this.weekProgressByDate = const {},
    this.historyByDate = const {},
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
      historyByDate: const {},
      streakStats: StreakStats.initial(),
      errorMessage: null,
      isSavingProgress: false,
    );
  }

  static String formatHabitDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  List<Habit> scheduledHabitsFor([DateTime? date]) {
    final target = date ?? DateTime.now();
    return habits.where((h) => h.isScheduledFor(target)).toList();
  }

  int valueForHabit(String habitId) {
    final logged = todayProgress.habitLogs[habitId];
    if (logged != null) return logged;
    if (todayProgress.completedHabitIds.contains(habitId)) {
      final matching = habits.where((h) => h.id == habitId);
      if (matching.isNotEmpty) return matching.first.targetValue;
      return 1;
    }
    return 0;
  }

  bool isHabitCompletedToday(String habitId) =>
      todayProgress.completedHabitIds.contains(habitId);

  int get scheduledCompletedTodayCount {
    final scheduled = scheduledHabitsFor();
    return scheduled
        .where((h) => todayProgress.completedHabitIds.contains(h.id))
        .length;
  }

  double get todayDisciplineRatio {
    final scheduled = scheduledHabitsFor();
    if (scheduled.isEmpty) return 0.0;
    return (scheduledCompletedTodayCount / scheduled.length).clamp(0.0, 1.0);
  }

  int get todayDisciplinePercent => (todayDisciplineRatio * 100).round();

  bool get allScheduledHabitsCompleted {
    final scheduled = scheduledHabitsFor();
    return scheduled.isNotEmpty &&
        scheduledCompletedTodayCount == scheduled.length;
  }

  /// Consistency percentage across elapsed days of the current week (Mon..Today).
  int weeklyConsistencyPercent({bool todayQuestCompleted = false}) {
    final entries = buildCurrentWeekEntries(
      todayQuestCompleted: todayQuestCompleted,
    );
    final elapsed = entries.where((e) => e.status != WeekDayStatus.future);
    if (elapsed.isEmpty) return 0;
    final done = elapsed.where((e) => e.status == WeekDayStatus.done).length;
    return ((done / elapsed.length) * 100).round().clamp(0, 100);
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
    Map<String, DailyProgress>? historyByDate,
    StreakStats? streakStats,
    String? errorMessage,
    bool? isSavingProgress,
  }) {
    return HabitsState(
      isLoading: isLoading ?? this.isLoading,
      habits: habits ?? this.habits,
      todayProgress: todayProgress ?? this.todayProgress,
      weekProgressByDate: weekProgressByDate ?? this.weekProgressByDate,
      historyByDate: historyByDate ?? this.historyByDate,
      streakStats: streakStats ?? this.streakStats,
      errorMessage: errorMessage,
      isSavingProgress: isSavingProgress ?? this.isSavingProgress,
    );
  }
}

class HabitsNotifier extends StateNotifier<HabitsState> {
  final HabitsService _service;
  final Ref _ref;

  HabitsNotifier(this._service, this._ref) : super(HabitsState.initial()) {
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

      final mergedHistory = Map<String, DailyProgress>.from(state.historyByDate)
        ..addAll(weekMap);

      state = state.copyWith(
        isLoading: false,
        habits: habits,
        todayProgress: progress,
        weekProgressByDate: weekMap,
        historyByDate: mergedHistory,
        streakStats: stats,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> loadMonthHistory(DateTime month) async {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    try {
      final entries = await _service.listProgressRange(
        from: _formatDate(first),
        to: _formatDate(last),
      );
      if (!mounted) return;
      final updated = Map<String, DailyProgress>.from(state.historyByDate);
      for (final e in entries) {
        updated[e.date] = e;
      }
      state = state.copyWith(historyByDate: updated);
    } catch (_) {}
  }

  Future<void> toggleHabit(String habitId) async {
    final habit = state.habits.where((h) => h.id == habitId).firstOrNull;
    final currentIds = List<String>.from(state.todayProgress.completedHabitIds);
    final updatedLogs = Map<String, int>.from(state.todayProgress.habitLogs);
    final wasCompleted = currentIds.contains(habitId);

    if (wasCompleted) {
      currentIds.remove(habitId);
      if (habit != null && !habit.isBoolean) {
        updatedLogs[habitId] = 0;
      }
    } else {
      currentIds.add(habitId);
      if (habit != null && !habit.isBoolean) {
        updatedLogs[habitId] = habit.targetValue;
      }
    }

    await _applyAndPersistProgress(
      state.todayProgress.copyWith(
        completedHabitIds: currentIds,
        habitLogs: updatedLogs,
      ),
      feedbackLabel: !wasCompleted ? (habit?.name ?? 'Habit Completed') : null,
      feedbackStat: !wasCompleted ? habit?.statType : null,
      justCompletedHabit: !wasCompleted,
    );
  }

  Future<void> setHabitProgressValue(String habitId, int newValue) async {
    final habit = state.habits.where((h) => h.id == habitId).firstOrNull;
    if (habit == null) return;

    final clamped = newValue.clamp(0, habit.targetValue * 10);
    final updatedLogs = Map<String, int>.from(state.todayProgress.habitLogs)
      ..[habitId] = clamped;
    final currentIds = List<String>.from(state.todayProgress.completedHabitIds);
    final wasCompleted = currentIds.contains(habitId);
    final nowCompleted = clamped >= habit.targetValue;

    if (nowCompleted && !wasCompleted) {
      currentIds.add(habitId);
    } else if (!nowCompleted && wasCompleted) {
      currentIds.remove(habitId);
    }

    await _applyAndPersistProgress(
      state.todayProgress.copyWith(
        completedHabitIds: currentIds,
        habitLogs: updatedLogs,
      ),
      feedbackLabel: (!wasCompleted && nowCompleted) ? habit.name : null,
      feedbackStat: (!wasCompleted && nowCompleted) ? habit.statType : null,
      justCompletedHabit: !wasCompleted && nowCompleted,
    );
  }

  Future<void> incrementHabitProgress(String habitId, {int delta = 1}) async {
    final current = state.valueForHabit(habitId);
    await setHabitProgressValue(habitId, current + delta);
  }

  Future<bool> saveDailyCheckIn({
    String? mood,
    int? energy,
    int? sleepQuality,
    double? weightKg,
    double? learningHours,
    String? notes,
  }) async {
    final updated = state.todayProgress.copyWith(
      mood: mood ?? state.todayProgress.mood,
      energy: energy ?? state.todayProgress.energy,
      sleepQuality: sleepQuality ?? state.todayProgress.sleepQuality,
      weightKg: weightKg ?? state.todayProgress.weightKg,
      learningHours: learningHours ?? state.todayProgress.learningHours,
      notes: notes ?? state.todayProgress.notes,
    );
    return _applyAndPersistProgress(
      updated,
      feedbackLabel: 'Daily Status Updated',
    );
  }

  Future<bool> saveDailyReflection({
    required double learningHours,
    required String mood,
    required String notes,
  }) async {
    return saveDailyCheckIn(
      learningHours: learningHours,
      mood: mood,
      notes: notes,
    );
  }

  Future<void> updateLearningHours(double hours) async {
    await saveDailyCheckIn(learningHours: hours);
  }

  Future<void> updateMood(String mood) async {
    await saveDailyCheckIn(mood: mood);
  }

  Future<void> updateNotes(String notes) async {
    await saveDailyCheckIn(notes: notes);
  }

  Future<bool> _applyAndPersistProgress(
    DailyProgress progress, {
    String? feedbackLabel,
    String? feedbackStat,
    bool justCompletedHabit = false,
  }) async {
    final prevStreak = state.streakStats.currentStreak;
    final prevShields = state.streakStats.shieldsRemaining;
    final prevAllCleared = state.allScheduledHabitsCompleted;

    final optimisticWeekMap = Map<String, DailyProgress>.from(
      state.weekProgressByDate,
    )..[progress.date] = progress;
    final optimisticHistory = Map<String, DailyProgress>.from(
      state.historyByDate,
    )..[progress.date] = progress;

    state = state.copyWith(
      todayProgress: progress,
      weekProgressByDate: optimisticWeekMap,
      historyByDate: optimisticHistory,
      isSavingProgress: true,
      errorMessage: null,
    );

    try {
      final result = await _service.upsertProgressWithMeta(
        date: progress.date,
        completedHabitIds: progress.completedHabitIds,
        habitLogs: progress.habitLogs,
        learningHours: progress.learningHours,
        mood: progress.mood,
        energy: progress.energy,
        sleepQuality: progress.sleepQuality,
        weightKg: progress.weightKg,
        notes: progress.notes,
      );
      if (!mounted) return true;

      final updatedWeekMap = Map<String, DailyProgress>.from(
        state.weekProgressByDate,
      )..[result.entry.date] = result.entry;
      final updatedHistory = Map<String, DailyProgress>.from(
        state.historyByDate,
      )..[result.entry.date] = result.entry;

      // Refresh habits list in background so per-habit streaks stay accurate
      List<Habit> refreshedHabits = state.habits;
      try {
        refreshedHabits = await _service.listHabits();
      } catch (_) {}
      if (!mounted) return true;

      state = state.copyWith(
        isSavingProgress: false,
        habits: refreshedHabits,
        todayProgress: result.entry,
        weekProgressByDate: updatedWeekMap,
        historyByDate: updatedHistory,
        streakStats: StreakStats(
          currentStreak: result.currentStreak,
          shieldsRemaining: result.shieldsRemaining,
        ),
      );

      final feedback = _ref.read(systemFeedbackProvider.notifier);
      if (result.xpGained > 0 || result.newLevel > result.oldLevel) {
        feedback.recordXpGain(
          xpGained: result.xpGained,
          newXp: result.xp,
          newLevel: result.newLevel,
          xpIntoLevel: result.xpIntoLevel,
          xpForNextLevel: result.xpForNextLevel,
          oldLevel: result.oldLevel,
          oldRank: result.oldRank,
          newRank: result.newRank,
          source: 'habit',
          label: feedbackLabel ?? 'Protocol Synced',
          statType: feedbackStat,
        );
      } else {
        _ref.read(authNotifierProvider.notifier).applyXpSnapshot(
              xp: result.xp,
              level: result.level,
              xpIntoLevel: result.xpIntoLevel,
              xpForNextLevel: result.xpForNextLevel,
            );
      }

      feedback.checkStreakMilestone(
        previousStreak: prevStreak,
        currentStreak: result.currentStreak,
        previousShields: prevShields,
        currentShields: result.shieldsRemaining,
      );

      if (justCompletedHabit &&
          !prevAllCleared &&
          state.allScheduledHabitsCompleted) {
        feedback.notifyAllHabitsCleared(state.scheduledHabitsFor().length);
      }

      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(isSavingProgress: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> createHabit(
    String name, {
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
      final newHabit = await _service.createHabit(
        name: name,
        color: color,
        icon: icon,
        schedule: schedule,
        habitType: habitType,
        targetValue: targetValue,
        unit: unit,
        xpReward: xpReward,
        statType: statType,
      );
      if (!mounted) return true;
      state = state.copyWith(habits: [...state.habits, newHabit]);
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateHabit(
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
      final updated = await _service.updateHabit(
        habitId,
        name: name,
        color: color,
        icon: icon,
        schedule: schedule,
        habitType: habitType,
        targetValue: targetValue,
        unit: unit,
        xpReward: xpReward,
        statType: statType,
      );
      if (!mounted) return true;
      state = state.copyWith(
        habits: state.habits.map((h) => h.id == habitId ? updated : h).toList(),
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> createStarterHabitsPack() async {
    const presets = [
      (
        name: 'Hydrate 3L Water',
        color: '#22D3EE',
        icon: 'water',
        type: 'numeric',
        target: 3,
        unit: 'L',
        xp: 10,
        stat: 'VIT',
      ),
      (
        name: 'Deep Focus Session',
        color: '#A855F7',
        icon: 'timer',
        type: 'timer',
        target: 900,
        unit: 'min',
        xp: 15,
        stat: 'END',
      ),
      (
        name: '10k Daily Steps',
        color: '#10B981',
        icon: 'walk',
        type: 'boolean',
        target: 1,
        unit: '',
        xp: 10,
        stat: 'AGI',
      ),
      (
        name: 'Morning Mobility',
        color: '#F59E0B',
        icon: 'bolt',
        type: 'boolean',
        target: 1,
        unit: '',
        xp: 10,
        stat: 'STR',
      ),
    ];

    var createdAny = false;
    for (final p in presets) {
      final ok = await createHabit(
        p.name,
        color: p.color,
        icon: p.icon,
        habitType: p.type,
        targetValue: p.target,
        unit: p.unit,
        xpReward: p.xp,
        statType: p.stat,
      );
      if (ok) createdAny = true;
    }
    return createdAny;
  }

  Future<bool> archiveHabit(String habitId) async {
    try {
      await _service.archiveHabit(habitId);
      if (!mounted) return true;
      final updated = state.habits.where((h) => h.id != habitId).toList();
      state = state.copyWith(habits: updated);
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }
}

final habitsNotifierProvider =
    StateNotifierProvider<HabitsNotifier, HabitsState>((ref) {
  final service = ref.watch(habitsServiceProvider);
  return HabitsNotifier(service, ref);
});
