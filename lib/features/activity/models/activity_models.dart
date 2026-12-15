class DailyActivityModel {
  final String date;
  final int steps;
  final int stepGoal;
  final int activeMinutes;
  final int activeGoalMinutes;
  final int distanceMeters;
  final int caloriesKcal;
  final String source;
  final bool stepGoalMet;
  final bool activeGoalMet;

  const DailyActivityModel({
    required this.date,
    this.steps = 0,
    this.stepGoal = 8000,
    this.activeMinutes = 0,
    this.activeGoalMinutes = 30,
    this.distanceMeters = 0,
    this.caloriesKcal = 0,
    this.source = 'sensor',
    this.stepGoalMet = false,
    this.activeGoalMet = false,
  });

  double get stepProgress =>
      stepGoal > 0 ? (steps / stepGoal).clamp(0.0, 1.0) : 0.0;

  double get activeProgress => activeGoalMinutes > 0
      ? (activeMinutes / activeGoalMinutes).clamp(0.0, 1.0)
      : 0.0;

  double get distanceKm => distanceMeters / 1000.0;

  factory DailyActivityModel.fromJson(Map<String, dynamic> json) {
    final steps = (json['steps'] as num?)?.toInt() ?? 0;
    final stepGoal = (json['step_goal'] as num?)?.toInt() ?? 8000;
    final activeMin = (json['active_minutes'] as num?)?.toInt() ?? 0;
    final activeGoal = (json['active_goal_minutes'] as num?)?.toInt() ?? 30;
    return DailyActivityModel(
      date: json['date'] as String? ?? '',
      steps: steps,
      stepGoal: stepGoal,
      activeMinutes: activeMin,
      activeGoalMinutes: activeGoal,
      distanceMeters: (json['distance_meters'] as num?)?.toInt() ??
          (steps * 0.76).round(),
      caloriesKcal: (json['calories_kcal'] as num?)?.toInt() ??
          (steps * 0.04).round(),
      source: json['source'] as String? ?? 'sensor',
      stepGoalMet: json['step_goal_met'] as bool? ?? (steps >= stepGoal),
      activeGoalMet:
          json['active_goal_met'] as bool? ?? (activeMin >= activeGoal),
    );
  }

  DailyActivityModel copyWith({
    String? date,
    int? steps,
    int? stepGoal,
    int? activeMinutes,
    int? activeGoalMinutes,
    int? distanceMeters,
    int? caloriesKcal,
    String? source,
    bool? stepGoalMet,
    bool? activeGoalMet,
  }) {
    final nextSteps = steps ?? this.steps;
    final nextStepGoal = stepGoal ?? this.stepGoal;
    final nextActive = activeMinutes ?? this.activeMinutes;
    final nextActiveGoal = activeGoalMinutes ?? this.activeGoalMinutes;
    return DailyActivityModel(
      date: date ?? this.date,
      steps: nextSteps,
      stepGoal: nextStepGoal,
      activeMinutes: nextActive,
      activeGoalMinutes: nextActiveGoal,
      distanceMeters: distanceMeters ?? (nextSteps * 0.76).round(),
      caloriesKcal: caloriesKcal ?? (nextSteps * 0.04).round(),
      source: source ?? this.source,
      stepGoalMet: stepGoalMet ?? (nextSteps >= nextStepGoal),
      activeGoalMet: activeGoalMet ?? (nextActive >= nextActiveGoal),
    );
  }
}

class ActivitySummaryModel {
  final List<DailyActivityModel> days;
  final int totalSteps;
  final int avgSteps;
  final int totalActiveMinutes;
  final int avgActiveMinutes;
  final int totalDistanceMeters;
  final int totalCaloriesKcal;
  final int goalsMetDays;
  final int stepGoal;
  final int activeGoalMinutes;

  const ActivitySummaryModel({
    this.days = const [],
    this.totalSteps = 0,
    this.avgSteps = 0,
    this.totalActiveMinutes = 0,
    this.avgActiveMinutes = 0,
    this.totalDistanceMeters = 0,
    this.totalCaloriesKcal = 0,
    this.goalsMetDays = 0,
    this.stepGoal = 8000,
    this.activeGoalMinutes = 30,
  });

  double get totalDistanceKm => totalDistanceMeters / 1000.0;

  factory ActivitySummaryModel.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'] as List<dynamic>? ?? const [];
    return ActivitySummaryModel(
      days: rawDays
          .whereType<Map<String, dynamic>>()
          .map(DailyActivityModel.fromJson)
          .toList(),
      totalSteps: (json['total_steps'] as num?)?.toInt() ?? 0,
      avgSteps: (json['avg_steps'] as num?)?.toInt() ?? 0,
      totalActiveMinutes: (json['total_active_minutes'] as num?)?.toInt() ?? 0,
      avgActiveMinutes: (json['avg_active_minutes'] as num?)?.toInt() ?? 0,
      totalDistanceMeters:
          (json['total_distance_meters'] as num?)?.toInt() ?? 0,
      totalCaloriesKcal: (json['total_calories_kcal'] as num?)?.toInt() ?? 0,
      goalsMetDays: (json['goals_met_days'] as num?)?.toInt() ?? 0,
      stepGoal: (json['step_goal'] as num?)?.toInt() ?? 8000,
      activeGoalMinutes: (json['active_goal_minutes'] as num?)?.toInt() ?? 30,
    );
  }
}

