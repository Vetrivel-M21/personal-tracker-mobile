import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../habits/models/daily_progress.dart';
import '../../habits/providers/habits_provider.dart';
import '../services/progress_service.dart';

final progressServiceProvider = Provider<ProgressService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ProgressService(apiClient: apiClient);
});

class DailyProgressState {
  final bool isLoading;
  final DailyProgress? progress;
  final String? error;

  const DailyProgressState({
    this.isLoading = false,
    this.progress,
    this.error,
  });

  DailyProgressState copyWith({
    bool? isLoading,
    DailyProgress? progress,
    String? error,
  }) {
    return DailyProgressState(
      isLoading: isLoading ?? this.isLoading,
      progress: progress ?? this.progress,
      error: error,
    );
  }
}

/// Thin compatibility facade delegating directly to [habitsNotifierProvider]
/// so habit completions and daily check-in vitals share a single canonical state.
class DailyProgressNotifier extends StateNotifier<DailyProgressState> {
  final Ref _ref;

  DailyProgressNotifier(this._ref)
      : super(
          DailyProgressState(
            isLoading: _ref.read(habitsNotifierProvider).isLoading,
            progress: _ref.read(habitsNotifierProvider).todayProgress,
            error: _ref.read(habitsNotifierProvider).errorMessage,
          ),
        ) {
    _ref.listen<HabitsState>(habitsNotifierProvider, (_, next) {
      if (!mounted) return;
      state = DailyProgressState(
        isLoading: next.isLoading || next.isSavingProgress,
        progress: next.todayProgress,
        error: next.errorMessage,
      );
    });
  }

  Future<void> fetchTodayProgress() =>
      _ref.read(habitsNotifierProvider.notifier).loadTodayData();

  Future<void> updateMood(String mood) =>
      _ref.read(habitsNotifierProvider.notifier).saveDailyCheckIn(mood: mood);

  Future<void> logJournal({
    required double learningHours,
    required String notes,
    required String mood,
    int? energy,
    int? sleepQuality,
    double? weightKg,
  }) async {
    await _ref.read(habitsNotifierProvider.notifier).saveDailyCheckIn(
          learningHours: learningHours,
          notes: notes,
          mood: mood,
          energy: energy,
          sleepQuality: sleepQuality,
          weightKg: weightKg,
        );
  }
}

final dailyProgressNotifierProvider =
    StateNotifierProvider<DailyProgressNotifier, DailyProgressState>((ref) {
  return DailyProgressNotifier(ref);
});
