import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../community/screens/community_screen.dart';
import '../../habits/screens/habits_screen.dart';
import '../../system/screens/hunter_quest_screen.dart';
import '../../tools/screens/focus_tools_screen.dart';
import '../../workouts/screens/workout_splits_screen.dart';
import '../models/notification_preferences.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

const String kSystemNotificationChannelId = 'eranker_system_channel';
const String kSystemNotificationChannelName = 'E-Ranker System Alerts';
const String kSystemNotificationChannelDesc =
    'Morning briefings, training session reminders, streak guards, and timer alerts.';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

class NotificationEngine {
  NotificationEngine._();
  static final NotificationEngine instance = NotificationEngine._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String? _cachedTimezone;

  static const int _idMorningWakeup = 1001;
  static const int _idWorkoutBase = 2000; // + weekday (1..7)
  static const int _idHabitSweep = 3001;
  static const int _idStreakRisk = 4001;
  static const int idFocusTimer = 5001;
  static const int idWorkoutRestTimer = 5002;
  static const int idHabitTimer = 5003;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      tz_data.initializeTimeZones();
      var localTz = await FlutterTimezone.getLocalTimezone();
      if (localTz == 'Asia/Calcutta') {
        localTz = 'Asia/Kolkata';
      }
      tz.Location? resolved;
      try {
        resolved = tz.getLocation(localTz);
      } catch (_) {
        resolved = _findLocationByOffset(DateTime.now().timeZoneOffset);
        if (resolved != null) {
          localTz = resolved.name;
        }
      }
      if (resolved != null) {
        _cachedTimezone = localTz;
        tz.setLocalLocation(resolved);
      } else {
        _cachedTimezone = 'UTC';
        tz.setLocalLocation(tz.UTC);
      }
    } catch (_) {
      final byOffset = _findLocationByOffset(DateTime.now().timeZoneOffset);
      if (byOffset != null) {
        _cachedTimezone = byOffset.name;
        tz.setLocalLocation(byOffset);
      } else {
        _cachedTimezone = 'UTC';
        tz.setLocalLocation(tz.UTC);
      }
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    try {
      await _local.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) {
          if (details.payload != null && details.payload!.isNotEmpty) {
            try {
              final map = jsonDecode(details.payload!) as Map<String, dynamic>;
              handleNavigationPayload(map);
            } catch (_) {}
          }
        },
      );

      const channel = AndroidNotificationChannel(
        kSystemNotificationChannelId,
        kSystemNotificationChannelName,
        description: kSystemNotificationChannelDesc,
        importance: Importance.high,
      );
      final androidPlugin = _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);
    } catch (_) {}

    if (!kIsWeb && Firebase.apps.isNotEmpty) {
      FirebaseMessaging.onMessage.listen((message) {
        final notif = message.notification;
        if (notif != null) {
          showImmediate(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: notif.title ?? 'E-Ranker System',
            body: notif.body ?? '',
            payload: message.data,
          );
        }
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        handleNavigationPayload(message.data);
      });

      final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMsg != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          handleNavigationPayload(initialMsg.data);
        });
      }
    }
  }

  String get localTimezone => _cachedTimezone ?? 'UTC';

  Future<bool> requestPermissions() async {
    var granted = true;
    try {
      if (!kIsWeb && Firebase.apps.isNotEmpty) {
        final settings = await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        granted = settings.authorizationStatus ==
                AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
      }
      final androidPlugin = _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final androidGranted =
          await androidPlugin?.requestNotificationsPermission();
      if (androidGranted != null) {
        granted = androidGranted;
      }
    } catch (_) {}
    return granted;
  }

  Future<bool> areNotificationsEnabled() async {
    try {
      final androidPlugin = _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await androidPlugin?.areNotificationsEnabled();
      if (enabled != null) return enabled;
    } catch (_) {}
    return true;
  }

  Future<String?> getFcmToken() async {
    try {
      if (kIsWeb) return null;
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      if (Firebase.apps.isEmpty) return null;
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  Stream<String> get onTokenRefresh {
    if (kIsWeb || Firebase.apps.isEmpty) {
      return const Stream<String>.empty();
    }
    return FirebaseMessaging.instance.onTokenRefresh;
  }

  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    Map<String, dynamic>? payload,
  }) async {
    await initialize();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        kSystemNotificationChannelId,
        kSystemNotificationChannelName,
        channelDescription: kSystemNotificationChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    try {
      await _local.show(
        id,
        title,
        body,
        details,
        payload: payload != null ? jsonEncode(payload) : null,
      );
    } catch (_) {}
  }

  Future<void> scheduleTimerAlert({
    required int id,
    required Duration delay,
    required String title,
    required String body,
    required String route,
  }) async {
    if (delay <= Duration.zero) return;
    await initialize();
    final scheduled = tz.TZDateTime.now(tz.local).add(delay);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        kSystemNotificationChannelId,
        kSystemNotificationChannelName,
        channelDescription: kSystemNotificationChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    try {
      await _local.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: jsonEncode({'route': route, 'type': 'timer'}),
      );
    } catch (_) {}
  }

  Future<void> cancelNotification(int id) async {
    try {
      await _local.cancel(id);
    } catch (_) {}
  }

  Future<void> rescheduleFromSetup({
    required NotificationPreferences prefs,
    required List<int> trainingWeekdays,
    String? splitName,
  }) async {
    await initialize();

    try {
      await _local.cancel(_idMorningWakeup);
      for (int wd = 1; wd <= 7; wd++) {
        await _local.cancel(_idWorkoutBase + wd);
      }
      await _local.cancel(_idHabitSweep);
      await _local.cancel(_idStreakRisk);
    } catch (_) {}

    if (!prefs.pushEnabled) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        kSystemNotificationChannelId,
        kSystemNotificationChannelName,
        channelDescription: kSystemNotificationChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    try {
      // 1. Morning Wakeup Briefing
      if (prefs.morningWakeupEnabled) {
        final nextMorning = _nextDailyTime(prefs.morningWakeupTime);
        if (nextMorning != null) {
          await _local.zonedSchedule(
            _idMorningWakeup,
            '☀️ Good Morning, Hunter',
            'A fresh day awaits—open your System Window to check today\'s steps, habits, and quest.',
            nextMorning,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: jsonEncode({'route': 'home', 'type': 'morning_wakeup'}),
          );
        }
      }

      // 2. Scheduled Workout Session Reminders (based on user's training weekdays)
      if (prefs.workoutReminderEnabled && trainingWeekdays.isNotEmpty) {
        final label = (splitName != null && splitName.isNotEmpty)
            ? splitName
            : 'Training Split';
        for (final wd in trainingWeekdays) {
          if (wd < 1 || wd > 7) continue;
          final nextDay = _nextWeekdayTime(wd, prefs.workoutReminderTime);
          if (nextDay != null) {
            await _local.zonedSchedule(
              _idWorkoutBase + wd,
              '💪 Time to Train, Hunter',
              '$label is up today. Even a focused session moves your Strength and EXP forward.',
              nextDay,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
              payload:
                  jsonEncode({'route': 'workout', 'type': 'workout_session'}),
            );
          }
        }
      }

      // 3. Evening Habit Sweep
      if (prefs.habitReminderEnabled) {
        final nextSweep = _nextDailyTime(prefs.habitReminderTime);
        if (nextSweep != null) {
          await _local.zonedSchedule(
            _idHabitSweep,
            '✨ Evening Check-In',
            'Wind down strong—tap off any remaining habits and log how you feel today.',
            nextSweep,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: jsonEncode({'route': 'habits', 'type': 'habit_sweep'}),
          );
        }
      }

      // 4. Streak Guard
      if (prefs.streakAlertEnabled) {
        final nextStreak = _nextDailyTime(prefs.streakAlertTime);
        if (nextStreak != null) {
          await _local.zonedSchedule(
            _idStreakRisk,
            '🔥 Keep Your Momentum Alive',
            'Quick reminder: one small check-in tonight keeps your hard-earned streak going.',
            nextStreak,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: jsonEncode({'route': 'home', 'type': 'streak_risk'}),
          );
        }
      }
    } catch (_) {}
  }

  tz.TZDateTime? _nextDailyTime(String hhmm) {
    final parsed = _parseHHMM(hhmm);
    if (parsed == null) return null;
    final now = tz.TZDateTime.now(tz.local);
    var target = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      parsed.$1,
      parsed.$2,
    );
    if (!target.isAfter(now)) {
      target = target.add(const Duration(days: 1));
    }
    return target;
  }

  tz.TZDateTime? _nextWeekdayTime(int isoWeekday, String hhmm) {
    final parsed = _parseHHMM(hhmm);
    if (parsed == null) return null;
    final now = tz.TZDateTime.now(tz.local);
    var target = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      parsed.$1,
      parsed.$2,
    );
    while (target.weekday != isoWeekday || !target.isAfter(now)) {
      target = target.add(const Duration(days: 1));
    }
    return target;
  }

  (int, int)? _parseHHMM(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return (h, m);
  }

  tz.Location? _findLocationByOffset(Duration offset) {
    final targetMs = offset.inMilliseconds;
    if (targetMs == 19800000) {
      try {
        return tz.getLocation('Asia/Kolkata');
      } catch (_) {}
    }
    try {
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.currentTimeZone.offset == targetMs) {
          return loc;
        }
      }
    } catch (_) {}
    return null;
  }

  static void handleNavigationPayload(Map<String, dynamic> data) {
    final route = (data['route'] ?? '').toString().toLowerCase();
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;

    switch (route) {
      case 'habits':
        nav.push(MaterialPageRoute(builder: (_) => const HabitsScreen()));
        break;
      case 'workout':
        nav.push(MaterialPageRoute(builder: (_) => const WorkoutSplitsScreen()));
        break;
      case 'quest':
        nav.push(MaterialPageRoute(builder: (_) => const HunterQuestScreen()));
        break;
      case 'focus':
        nav.push(MaterialPageRoute(builder: (_) => const FocusToolsScreen()));
        break;
      case 'community':
        nav.push(MaterialPageRoute(builder: (_) => const CommunityScreen()));
        break;
      default:
        break;
    }
  }
}
