import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/activity_models.dart';
import '../services/step_tracker_service.dart';

class ActivityState {
  final bool isLoading;
  final bool isSyncing;
  final bool hasPermission;
  final bool sensorAvailable;
  final int summaryDays;
  final DailyActivityModel today;
  final ActivitySummaryModel summary;
  final String? errorMessage;

  const ActivityState({
    this.isLoading = false,
    this.isSyncing = false,
    this.hasPermission = false,
    this.sensorAvailable = true,
    this.summaryDays = 7,
    required this.today,
    this.summary = const ActivitySummaryModel(),
    this.errorMessage,
  });

  factory ActivityState.initial() => ActivityState(
        today: DailyActivityModel(date: StepTrackerService.localDateKey()),
      );

  ActivityState copyWith({
    bool? isLoading,
    bool? isSyncing,
    bool? hasPermission,
    bool? sensorAvailable,
    int? summaryDays,
    DailyActivityModel? today,
    ActivitySummaryModel? summary,
    String? errorMessage,
  }) {
    return ActivityState(
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      hasPermission: hasPermission ?? this.hasPermission,
      sensorAvailable: sensorAvailable ?? this.sensorAvailable,
      summaryDays: summaryDays ?? this.summaryDays,
      today: today ?? this.today,
      summary: summary ?? this.summary,
      errorMessage: errorMessage,
    );
  }
}

final stepTrackerServiceProvider = Provider<StepTrackerService>(
  (_) => StepTrackerService(),
);

final activityNotifierProvider =
    StateNotifierProvider<ActivityNotifier, ActivityState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final tracker = ref.watch(stepTrackerServiceProvider);
  return ActivityNotifier(apiClient: apiClient, tracker: tracker);
});

class ActivityNotifier extends StateNotifier<ActivityState> {
  final ApiClient apiClient;
  final StepTrackerService tracker;

  StreamSubscription<dynamic>? _stepSub;
  Future<void> _eventQueue = Future<void>.value();
  DateTime? _lastEventAt;
  int _lastSyncedSteps = -1;
  int _lastSyncedMinutes = -1;
  bool _initialized = false;

  ActivityNotifier({
    required this.apiClient,
    required this.tracker,
  }) : super(ActivityState.initial());

  @override
  void dispose() {
    _stepSub?.cancel();
    super.dispose();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final granted = await tracker.hasPermission();
    final todayKey = StepTrackerService.localDateKey();
    StepBaselineState? baseline;
    if (granted) {
      baseline = await tracker.scheduleNativeWorker() ??
          await tracker.captureNativeSnapshot() ??
          await tracker.loadBaseline();
    } else {
      baseline = await tracker.loadBaseline();
    }

    DailyActivityModel today = state.today.copyWith(date: todayKey);
    ActivitySummaryModel summary = state.summary;

    try {
      final todayRes = await apiClient.dio.get(
        '/api/activity/today',
        queryParameters: {'date': todayKey},
      );
      today = DailyActivityModel.fromJson(todayRes.data as Map<String, dynamic>);

      final sumRes = await apiClient.dio.get(
        '/api/activity/summary',
        queryParameters: {'days': state.summaryDays, 'date': todayKey},
      );
      summary =
          ActivitySummaryModel.fromJson(sumRes.data as Map<String, dynamic>);
    } catch (_) {
      // Keep local/default state if offline.
    }

    if (baseline != null && baseline.date == todayKey) {
      final mergedSteps = baseline.todaySteps > today.steps
          ? baseline.todaySteps
          : today.steps;
      final mergedMin = baseline.activeMinutes > today.activeMinutes
          ? baseline.activeMinutes
          : today.activeMinutes;
      today = today.copyWith(
        steps: mergedSteps,
        activeMinutes: mergedMin,
      );
    }

    state = state.copyWith(
      isLoading: false,
      hasPermission: granted,
      today: today,
      summary: summary,
    );

    if (granted) {
      _startStepStream();
      if (baseline != null &&
          baseline.date == todayKey &&
          baseline.todaySteps > _lastSyncedSteps &&
          baseline.todaySteps > 0) {
        await syncToday();
      }
    }
  }

  /// Called when the app returns to foreground so background/closed steps appear immediately.
  Future<void> onAppResumed() async {
    if (!_initialized) {
      await initialize();
      return;
    }
    final granted = await tracker.hasPermission();
    if (!granted) return;

    final todayKey = StepTrackerService.localDateKey();
    final snap = await tracker.captureNativeSnapshot();
    if (snap != null && snap.date == todayKey) {
      final mergedSteps =
          snap.todaySteps > state.today.steps ? snap.todaySteps : state.today.steps;
      final mergedMin = snap.activeMinutes > state.today.activeMinutes
          ? snap.activeMinutes
          : state.today.activeMinutes;
      state = state.copyWith(
        hasPermission: true,
        today: state.today.copyWith(
          date: todayKey,
          steps: mergedSteps,
          activeMinutes: mergedMin,
        ),
      );
      if (mergedSteps > _lastSyncedSteps || mergedMin > _lastSyncedMinutes) {
        await syncToday();
      }
    }
    _startStepStream();
  }

  /// Flushes any unsynced steps to the backend when the app is backgrounded or closed.
  Future<void> flushPendingSync() async {
    if (!state.hasPermission || state.isSyncing) return;
    if (state.today.steps > _lastSyncedSteps ||
        state.today.activeMinutes > _lastSyncedMinutes) {
      await syncToday();
    }
  }

  Future<bool> enableStepTracking() async {
    final granted = await tracker.requestPermission();
    state = state.copyWith(hasPermission: granted);
    if (granted) {
      await tracker.scheduleNativeWorker();
      _startStepStream();
    }
    return granted;
  }

  void _startStepStream() {
    _stepSub?.cancel();
    if (kIsWeb) {
      state = state.copyWith(sensorAvailable: false);
      return;
    }

    _stepSub = tracker.stepCountStream().listen(
      (event) {
        _eventQueue = _eventQueue.then((_) => _processStepEvent(event.steps));
      },
      onError: (_) {
        state = state.copyWith(sensorAvailable: false);
      },
      cancelOnError: false,
    );
  }

  Future<void> _processStepEvent(int rawBootSteps) async {
    final now = DateTime.now();
    final todayKey = StepTrackerService.localDateKey(now);

    StepBaselineState? next = await tracker.recordRawBootStepsNative(rawBootSteps);
    if (next == null) {
      final prev = await tracker.loadBaseline();
      final elapsed = _lastEventAt == null
          ? 0
          : now.difference(_lastEventAt!).inSeconds;
      next = computeNextStepBaseline(
        todayKey: todayKey,
        previous: prev,
        currentRawBootSteps: rawBootSteps,
        elapsedSecondsSinceLastEvent: elapsed,
      );
      await tracker.saveBaseline(next);
    }
    _lastEventAt = now;

    final mergedSteps =
        next.todaySteps > state.today.steps ? next.todaySteps : state.today.steps;
    final mergedMinutes = next.activeMinutes > state.today.activeMinutes
        ? next.activeMinutes
        : state.today.activeMinutes;

    state = state.copyWith(
      sensorAvailable: true,
      today: state.today.copyWith(
        date: todayKey,
        steps: mergedSteps,
        activeMinutes: mergedMinutes,
        source: 'sensor',
      ),
    );

    if ((mergedSteps - _lastSyncedSteps).abs() >= 25 ||
        (mergedMinutes - _lastSyncedMinutes).abs() >= 1) {
      await syncToday();
    }
  }

  Future<void> syncToday({
    int? manualSteps,
    int? manualActiveMinutes,
  }) async {
    final isManual = manualSteps != null || manualActiveMinutes != null;
    final steps = manualSteps ?? state.today.steps;
    final activeMinutes = manualActiveMinutes ?? state.today.activeMinutes;
    final todayKey = StepTrackerService.localDateKey();

    state = state.copyWith(isSyncing: true, errorMessage: null);
    try {
      final res = await apiClient.dio.put(
        '/api/activity/today',
        data: {
          'date': todayKey,
          'steps': steps,
          'active_minutes': activeMinutes,
          'distance_meters': (steps * 0.76).round(),
          'calories_kcal': (steps * 0.04).round(),
          'source': isManual ? 'manual' : 'sensor',
        },
      );
      final updated =
          DailyActivityModel.fromJson(res.data as Map<String, dynamic>);
      _lastSyncedSteps = updated.steps;
      _lastSyncedMinutes = updated.activeMinutes;

      if (isManual) {
        final prev = await tracker.loadBaseline();
        await tracker.saveBaseline(
          StepBaselineState(
            date: todayKey,
            lastRawBootSteps: prev?.lastRawBootSteps,
            todaySteps: updated.steps,
            activeSeconds: updated.activeMinutes * 60,
          ),
        );
      }

      state = state.copyWith(isSyncing: false, today: updated);
      await loadSummary(state.summaryDays);
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        errorMessage: parseDioError(e).message,
      );
    }
  }

  Future<void> loadSummary(int days) async {
    final todayKey = StepTrackerService.localDateKey();
    state = state.copyWith(summaryDays: days);
    try {
      final res = await apiClient.dio.get(
        '/api/activity/summary',
        queryParameters: {'days': days, 'date': todayKey},
      );
      final summary =
          ActivitySummaryModel.fromJson(res.data as Map<String, dynamic>);
      state = state.copyWith(summary: summary);
    } catch (_) {}
  }

  Future<bool> updateGoals({
    required int stepGoal,
    required int activeGoalMinutes,
  }) async {
    state = state.copyWith(isSyncing: true, errorMessage: null);
    try {
      await apiClient.dio.patch(
        '/api/activity/goals',
        data: {
          'step_goal': stepGoal,
          'active_goal_minutes': activeGoalMinutes,
        },
      );
      state = state.copyWith(
        isSyncing: false,
        today: state.today.copyWith(
          stepGoal: stepGoal,
          activeGoalMinutes: activeGoalMinutes,
        ),
      );
      await loadSummary(state.summaryDays);
      return true;
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        errorMessage: parseDioError(e).message,
      );
      return false;
    }
  }
}

