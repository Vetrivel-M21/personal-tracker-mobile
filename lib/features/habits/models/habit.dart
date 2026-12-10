class Habit {
  final String id;
  final String name;
  final String color;
  final String icon;
  final int schedule;
  final String habitType; // 'boolean', 'numeric', 'timer'
  final int targetValue;
  final String unit;
  final int xpReward;
  final String statType; // 'STR', 'AGI', 'VIT', 'END'
  final int currentStreak;
  final int bestStreak;
  final DateTime? archivedAt;
  final DateTime createdAt;

  const Habit({
    required this.id,
    required this.name,
    required this.color,
    required this.icon,
    required this.schedule,
    this.habitType = 'boolean',
    this.targetValue = 1,
    this.unit = '',
    this.xpReward = 10,
    this.statType = 'VIT',
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.archivedAt,
    required this.createdAt,
  });

  bool get isBoolean => habitType == 'boolean';
  bool get isNumeric => habitType == 'numeric';
  bool get isTimer => habitType == 'timer';

  /// Bitmask check using ISO weekday (1=Mon .. 7=Sun -> bits 0..6).
  bool isScheduledFor(DateTime date) {
    if (schedule <= 0) return true;
    final bit = 1 << (date.weekday - 1);
    return (schedule & bit) != 0;
  }

  String targetSummary(int currentValue) {
    if (isBoolean) return '';
    if (isTimer) {
      final targetMin = (targetValue / 60).ceil();
      final currMin = (currentValue / 60).floor();
      return '$currMin/${targetMin}m';
    }
    return unit.isNotEmpty
        ? '$currentValue/$targetValue $unit'
        : '$currentValue/$targetValue';
  }

  factory Habit.fromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'] as String,
      name: json['name'] as String,
      color: json['color'] as String? ?? '#22D3EE',
      icon: json['icon'] as String? ?? 'check',
      schedule: json['schedule'] as int? ?? 127,
      habitType: json['habit_type'] as String? ?? 'boolean',
      targetValue: (json['target_value'] as int? ?? 1).clamp(1, 100000),
      unit: json['unit'] as String? ?? '',
      xpReward: (json['xp_reward'] as int? ?? 10).clamp(5, 50),
      statType: (json['stat_type'] as String? ?? 'VIT').toUpperCase(),
      currentStreak: json['current_streak'] as int? ?? 0,
      bestStreak: json['best_streak'] as int? ?? 0,
      archivedAt: json['archived_at'] != null
          ? DateTime.tryParse(json['archived_at'] as String)
          : null,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'icon': icon,
      'schedule': schedule,
      'habit_type': habitType,
      'target_value': targetValue,
      'unit': unit,
      'xp_reward': xpReward,
      'stat_type': statType,
      'current_streak': currentStreak,
      'best_streak': bestStreak,
      if (archivedAt != null) 'archived_at': archivedAt!.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  Habit copyWith({
    String? id,
    String? name,
    String? color,
    String? icon,
    int? schedule,
    String? habitType,
    int? targetValue,
    String? unit,
    int? xpReward,
    String? statType,
    int? currentStreak,
    int? bestStreak,
    DateTime? archivedAt,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      schedule: schedule ?? this.schedule,
      habitType: habitType ?? this.habitType,
      targetValue: targetValue ?? this.targetValue,
      unit: unit ?? this.unit,
      xpReward: xpReward ?? this.xpReward,
      statType: statType ?? this.statType,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      archivedAt: archivedAt ?? this.archivedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
