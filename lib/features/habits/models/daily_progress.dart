class DailyProgress {
  final String id;
  final String date;
  final List<String> completedHabitIds;
  final Map<String, int> habitLogs;
  final double learningHours;
  final String mood;
  final int? energy; // 1..5
  final int? sleepQuality; // 1..5
  final double? weightKg;
  final String notes;

  const DailyProgress({
    required this.id,
    required this.date,
    required this.completedHabitIds,
    this.habitLogs = const {},
    required this.learningHours,
    required this.mood,
    this.energy,
    this.sleepQuality,
    this.weightKg,
    required this.notes,
  });

  factory DailyProgress.empty(String date) {
    return DailyProgress(
      id: '',
      date: date,
      completedHabitIds: const [],
      habitLogs: const {},
      learningHours: 0.0,
      mood: 'Good',
      energy: null,
      sleepQuality: null,
      weightKg: null,
      notes: '',
    );
  }

  factory DailyProgress.fromJson(Map<String, dynamic> json) {
    final rawLogs = json['habit_logs'];
    final Map<String, int> parsedLogs = {};
    if (rawLogs is Map) {
      for (final entry in rawLogs.entries) {
        final v = entry.value;
        if (v is num) {
          parsedLogs[entry.key.toString()] = v.toInt();
        }
      }
    }

    return DailyProgress(
      id: json['id'] as String? ?? '',
      date: json['date'] as String? ?? '',
      completedHabitIds: (json['completed_habit_ids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      habitLogs: parsedLogs,
      learningHours: (json['learning_hours'] as num?)?.toDouble() ?? 0.0,
      mood: json['mood'] as String? ?? 'Good',
      energy: (json['energy'] as num?)?.toInt(),
      sleepQuality: (json['sleep_quality'] as num?)?.toInt(),
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      notes: json['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'completed_habit_ids': completedHabitIds,
      if (habitLogs.isNotEmpty) 'habit_logs': habitLogs,
      'learning_hours': learningHours,
      'mood': mood,
      if (energy != null) 'energy': energy,
      if (sleepQuality != null) 'sleep_quality': sleepQuality,
      if (weightKg != null) 'weight_kg': weightKg,
      'notes': notes,
    };
  }

  DailyProgress copyWith({
    String? id,
    String? date,
    List<String>? completedHabitIds,
    Map<String, int>? habitLogs,
    double? learningHours,
    String? mood,
    int? energy,
    int? sleepQuality,
    double? weightKg,
    String? notes,
  }) {
    return DailyProgress(
      id: id ?? this.id,
      date: date ?? this.date,
      completedHabitIds: completedHabitIds ?? this.completedHabitIds,
      habitLogs: habitLogs ?? this.habitLogs,
      learningHours: learningHours ?? this.learningHours,
      mood: mood ?? this.mood,
      energy: energy ?? this.energy,
      sleepQuality: sleepQuality ?? this.sleepQuality,
      weightKg: weightKg ?? this.weightKg,
      notes: notes ?? this.notes,
    );
  }
}
