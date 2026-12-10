class NotificationPreferences {
  final bool pushEnabled;
  final bool morningWakeupEnabled;
  final String morningWakeupTime;
  final bool workoutReminderEnabled;
  final String workoutReminderTime;
  final bool habitReminderEnabled;
  final String habitReminderTime;
  final bool streakAlertEnabled;
  final String streakAlertTime;
  final bool socialEnabled;
  final String quietStart;
  final String quietEnd;

  const NotificationPreferences({
    this.pushEnabled = true,
    this.morningWakeupEnabled = true,
    this.morningWakeupTime = '07:30',
    this.workoutReminderEnabled = true,
    this.workoutReminderTime = '18:00',
    this.habitReminderEnabled = true,
    this.habitReminderTime = '20:00',
    this.streakAlertEnabled = true,
    this.streakAlertTime = '21:00',
    this.socialEnabled = true,
    this.quietStart = '22:30',
    this.quietEnd = '06:30',
  });

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      pushEnabled: json['push_enabled'] as bool? ?? true,
      morningWakeupEnabled: json['morning_wakeup_enabled'] as bool? ?? true,
      morningWakeupTime: json['morning_wakeup_time'] as String? ?? '07:30',
      workoutReminderEnabled:
          json['workout_reminder_enabled'] as bool? ?? true,
      workoutReminderTime: json['workout_reminder_time'] as String? ?? '18:00',
      habitReminderEnabled: json['habit_reminder_enabled'] as bool? ?? true,
      habitReminderTime: json['habit_reminder_time'] as String? ?? '20:00',
      streakAlertEnabled: json['streak_alert_enabled'] as bool? ?? true,
      streakAlertTime: json['streak_alert_time'] as String? ?? '21:00',
      socialEnabled: json['social_enabled'] as bool? ?? true,
      quietStart: json['quiet_start'] as String? ?? '22:30',
      quietEnd: json['quiet_end'] as String? ?? '06:30',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'push_enabled': pushEnabled,
      'morning_wakeup_enabled': morningWakeupEnabled,
      'morning_wakeup_time': morningWakeupTime,
      'workout_reminder_enabled': workoutReminderEnabled,
      'workout_reminder_time': workoutReminderTime,
      'habit_reminder_enabled': habitReminderEnabled,
      'habit_reminder_time': habitReminderTime,
      'streak_alert_enabled': streakAlertEnabled,
      'streak_alert_time': streakAlertTime,
      'social_enabled': socialEnabled,
      'quiet_start': quietStart,
      'quiet_end': quietEnd,
    };
  }

  NotificationPreferences copyWith({
    bool? pushEnabled,
    bool? morningWakeupEnabled,
    String? morningWakeupTime,
    bool? workoutReminderEnabled,
    String? workoutReminderTime,
    bool? habitReminderEnabled,
    String? habitReminderTime,
    bool? streakAlertEnabled,
    String? streakAlertTime,
    bool? socialEnabled,
    String? quietStart,
    String? quietEnd,
  }) {
    return NotificationPreferences(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      morningWakeupEnabled: morningWakeupEnabled ?? this.morningWakeupEnabled,
      morningWakeupTime: morningWakeupTime ?? this.morningWakeupTime,
      workoutReminderEnabled:
          workoutReminderEnabled ?? this.workoutReminderEnabled,
      workoutReminderTime: workoutReminderTime ?? this.workoutReminderTime,
      habitReminderEnabled: habitReminderEnabled ?? this.habitReminderEnabled,
      habitReminderTime: habitReminderTime ?? this.habitReminderTime,
      streakAlertEnabled: streakAlertEnabled ?? this.streakAlertEnabled,
      streakAlertTime: streakAlertTime ?? this.streakAlertTime,
      socialEnabled: socialEnabled ?? this.socialEnabled,
      quietStart: quietStart ?? this.quietStart,
      quietEnd: quietEnd ?? this.quietEnd,
    );
  }
}
