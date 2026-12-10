import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_tracker_mobile/core/network/api_client.dart';
import 'package:personal_tracker_mobile/core/storage/secure_storage_service.dart';
import 'package:personal_tracker_mobile/core/theme/app_theme.dart';
import 'package:personal_tracker_mobile/features/auth/providers/auth_provider.dart';
import 'package:personal_tracker_mobile/features/habits/models/daily_progress.dart';
import 'package:personal_tracker_mobile/features/habits/models/habit.dart';
import 'package:personal_tracker_mobile/features/habits/services/habits_service.dart';
import 'package:personal_tracker_mobile/features/home/widgets/daily_status_summary_card.dart';
import 'package:personal_tracker_mobile/features/home/widgets/quick_habits_window.dart';
import 'package:personal_tracker_mobile/features/home/widgets/system_stats_window.dart';
import 'package:personal_tracker_mobile/features/system/models/level_up_event.dart';
import 'package:personal_tracker_mobile/features/system/providers/hunter_provider.dart';
import 'package:personal_tracker_mobile/features/system/providers/xp_feedback_provider.dart';
import 'package:personal_tracker_mobile/features/system/widgets/level_up_overlay.dart';
import 'package:personal_tracker_mobile/features/system/widgets/system_feedback_overlay.dart';

class _FakeSecureStorageService implements SecureStorageService {
  @override
  Future<String?> getAccessToken() async => 'fake-access-token';

  @override
  Future<String?> getRefreshToken() async => 'fake-refresh-token';

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}

  @override
  Future<void> saveUserId(String userId) async {}

  @override
  Future<String?> getUserId() async => 'user-1';

  @override
  Future<void> saveFeatureFlagsJson(String json) async {}

  @override
  Future<String?> getFeatureFlagsJson() async => null;

  @override
  Future<void> saveOnboardingDraftJson(String json) async {}

  @override
  Future<String?> getOnboardingDraftJson() async => null;

  @override
  Future<void> clearOnboardingDraft() async {}

  @override
  Future<void> clearAll() async {}
}

class _CallbackAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _CallbackAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object payload, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(payload),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('E-Ranker Models & Services', () {
    test('HabitsService.getStats parses root-level and nested streak payloads', () async {
      final storage = _FakeSecureStorageService();
      final client = ApiClient(storage: storage);

      client.dio.httpClientAdapter = _CallbackAdapter((options) async {
        expect(options.path, '/api/me/stats');
        return _jsonResponse({
          'current_streak': 9,
          'shields_remaining': 2,
        });
      });

      final service = HabitsService(apiClient: client);
      final rootStats = await service.getStats();
      expect(rootStats.currentStreak, 9);
      expect(rootStats.shieldsRemaining, 2);

      client.dio.httpClientAdapter = _CallbackAdapter((options) async {
        return _jsonResponse({
          'streak': {
            'current_streak': 5,
            'shields_remaining': 1,
          },
        });
      });

      final nestedStats = await service.getStats();
      expect(nestedStats.currentStreak, 5);
      expect(nestedStats.shieldsRemaining, 1);
    });

    test('Habit parses numeric/timer fields and checks weekday bitmask', () {
      // Bitmask 5 = bit 0 (Mon) + bit 2 (Wed)
      final habit = Habit.fromJson({
        'id': 'h-water',
        'name': 'Hydrate 3L Water',
        'color': '#22D3EE',
        'icon': 'water',
        'schedule': 5,
        'habit_type': 'numeric',
        'target_value': 3,
        'unit': 'L',
        'xp_reward': 15,
        'stat_type': 'end',
        'current_streak': 4,
        'best_streak': 11,
        'created_at': '2026-01-01T00:00:00Z',
      });

      expect(habit.isNumeric, isTrue);
      expect(habit.isBoolean, isFalse);
      expect(habit.targetValue, 3);
      expect(habit.unit, 'L');
      expect(habit.xpReward, 15);
      expect(habit.statType, 'END');
      expect(habit.currentStreak, 4);
      expect(habit.bestStreak, 11);
      expect(habit.targetSummary(2), '2/3 L');

      // 2026-01-05 is a Monday; 2026-01-06 is Tuesday; 2026-01-07 is Wednesday
      expect(habit.isScheduledFor(DateTime(2026, 1, 5)), isTrue);
      expect(habit.isScheduledFor(DateTime(2026, 1, 6)), isFalse);
      expect(habit.isScheduledFor(DateTime(2026, 1, 7)), isTrue);
    });

    test('DailyProgress & ProgressSaveResult parse habit_logs, condition metrics, and XP delta', () {
      final result = ProgressSaveResult.fromJson({
        'entry': {
          'id': 'prog-1',
          'date': '2026-12-07',
          'completed_habit_ids': ['h1', 'h2'],
          'habit_logs': {'h1': 3, 'h2': 900},
          'learning_hours': 1.5,
          'mood': 'Great',
          'energy': 5,
          'sleep_quality': 4,
          'weight_kg': 72.5,
          'notes': 'Locked in.',
        },
        'xp': 125,
        'level': 2,
        'rank': 'E',
        'xp_into_level': 75,
        'xp_for_next_level': 150,
        'current_streak': 7,
        'shields_remaining': 1,
        'xp_gained': 20,
        'old_level': 1,
        'new_level': 2,
        'old_rank': 'E',
        'new_rank': 'E',
      });

      expect(result.entry.habitLogs['h1'], 3);
      expect(result.entry.habitLogs['h2'], 900);
      expect(result.entry.energy, 5);
      expect(result.entry.sleepQuality, 4);
      expect(result.entry.weightKg, 72.5);
      expect(result.entry.mood, 'Great');
      expect(result.entry.learningHours, 1.5);
      expect(result.xpGained, 20);
      expect(result.oldLevel, 1);
      expect(result.newLevel, 2);
      expect(result.currentStreak, 7);
      expect(result.shieldsRemaining, 1);
    });
  });

  group('E-Ranker Daily Loop Widgets', () {
    testWidgets(
      'QuickHabitsWindow empty state loads starter protocols, supports boolean/numeric/timer, XP burst, and level up',
      (WidgetTester tester) async {
        final storage = _FakeSecureStorageService();
        final apiClient = ApiClient(storage: storage);

        final List<Map<String, dynamic>> serverHabits = [];
        Map<String, dynamic> serverProgress = {
          'id': 'p1',
          'date': '2026-12-07',
          'completed_habit_ids': <String>[],
          'habit_logs': <String, int>{},
          'learning_hours': 0.0,
          'mood': 'Good',
          'notes': '',
        };
        int serverXp = 35;
        int serverLevel = 1;
        int createdCounter = 0;

        apiClient.dio.httpClientAdapter = _CallbackAdapter((options) async {
          final path = options.path;
          final method = options.method;

          if (path == '/api/me') {
            return _jsonResponse({
              'id': 'user-1',
              'username': 'jinwoo',
              'display_name': 'Sung Jinwoo',
              'xp': serverXp,
              'level': serverLevel,
              'xp_into_level': serverXp,
              'xp_for_next_level': 50,
              'has_password': true,
              'profile_private': false,
              'hide_habits': false,
              'referral_code': 'JINWOO1',
              'is_admin': false,
              'created_at': '2026-01-01T00:00:00Z',
            });
          }

          if (path == '/api/hunter/today-quest') {
            return _jsonResponse({
              'id': 'q1',
              'user_id': 'user-1',
              'quest_date': '2026-12-07',
              'rank': 'E',
              'kind': 'program',
              'title': 'System Conditioning',
              'status': 'pending',
              'reward_xp': 50,
              'items': const [],
            });
          }

          if (path == '/api/hunter/profile') {
            return _jsonResponse({
              'xp': serverXp,
              'level': serverLevel,
              'rank': 'E',
              'xp_into_level': 0,
              'xp_for_next_level': 150,
              'active_title': 'Awakened',
              'unlocked_titles': const ['Awakened'],
              'stats': {
                'str': 14,
                'agi': 12,
                'vit': 13,
                'end': 11,
                'streak_shields': 1,
              },
              'completed_quests_total': 1,
            });
          }

          if (path == '/api/habits' && method == 'GET') {
            return _jsonResponse(serverHabits);
          }

          if (path == '/api/habits' && method == 'POST') {
            createdCounter++;
            final body = Map<String, dynamic>.from(options.data as Map);
            final created = {
              'id': 'habit-$createdCounter',
              'name': body['name'],
              'color': body['color'] ?? '#22D3EE',
              'icon': body['icon'] ?? 'check',
              'schedule': body['schedule'] ?? 127,
              'habit_type': body['habit_type'] ?? 'boolean',
              'target_value': body['target_value'] ?? 1,
              'unit': body['unit'] ?? '',
              'xp_reward': body['xp_reward'] ?? 10,
              'stat_type': body['stat_type'] ?? 'VIT',
              'current_streak': 0,
              'best_streak': 0,
              'created_at': '2026-12-07T00:00:00Z',
            };
            serverHabits.add(created);
            return _jsonResponse(created, statusCode: 201);
          }

          if (path == '/api/me/stats') {
            return _jsonResponse({
              'current_streak': 3,
              'shields_remaining': 1,
            });
          }

          if (path.startsWith('/api/progress/') && method == 'GET') {
            return _jsonResponse(serverProgress);
          }

          if (path == '/api/progress' && method == 'GET') {
            return _jsonResponse({
              'entries': [serverProgress],
            });
          }

          if (path.startsWith('/api/progress/') && method == 'PUT') {
            final body = Map<String, dynamic>.from(options.data as Map);
            final ids = List<String>.from(
              body['completed_habit_ids'] as List? ?? const [],
            );
            final logs = Map<String, int>.from(
              (body['habit_logs'] as Map?)?.map(
                    (k, v) => MapEntry(k.toString(), (v as num).toInt()),
                  ) ??
                  const {},
            );

            serverProgress = {
              ...serverProgress,
              'completed_habit_ids': ids,
              'habit_logs': logs,
              'mood': body['mood'] ?? serverProgress['mood'],
              if (body['energy'] != null) 'energy': body['energy'],
              'notes': body['notes'] ?? serverProgress['notes'],
            };

            final oldLevel = serverLevel;
            int xpGained = 0;
            if (ids.contains('habit-3') && serverXp < 55) {
              xpGained = 20;
              serverXp += xpGained;
              serverLevel = 2;
            }

            return _jsonResponse({
              'entry': serverProgress,
              'xp': serverXp,
              'level': serverLevel,
              'rank': 'E',
              'xp_into_level': serverXp >= 50 ? serverXp - 50 : serverXp,
              'xp_for_next_level': 150,
              'current_streak': 3,
              'shields_remaining': 1,
              'xp_gained': xpGained,
              'old_level': oldLevel,
              'new_level': serverLevel,
              'old_rank': 'E',
              'new_rank': 'E',
            });
          }

          return _jsonResponse({});
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStorageProvider.overrideWithValue(storage),
              apiClientProvider.overrideWithValue(apiClient),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: Scaffold(
                body: Stack(
                  children: [
                    SingleChildScrollView(
                      child: Consumer(
                        builder: (context, ref, _) {
                          ref.listen<LevelUpEvent?>(
                            hunterNotifierProvider.select((s) => s.pendingLevelUp),
                            (prev, next) {
                              if (next != null) {
                                WidgetsBinding.instance.addPostFrameCallback((_) {
                                  if (!context.mounted) return;
                                  LevelUpOverlay.show(
                                    context,
                                    event: next,
                                    onContinue: () {
                                      ref
                                          .read(hunterNotifierProvider.notifier)
                                          .clearLevelUp();
                                    },
                                  );
                                });
                              }
                            },
                          );
                          return const Column(
                            children: [
                              QuickHabitsWindow(),
                              DailyStatusSummaryCard(),
                              SystemStatsWindow(),
                            ],
                          );
                        },
                      ),
                    ),
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: SystemFeedbackOverlay(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // 1. Empty state + Starter Pack
        expect(find.text('No Active Protocols'), findsOneWidget);
        expect(find.text('LOAD STARTER PROTOCOLS'), findsOneWidget);

        await tester.tap(find.text('LOAD STARTER PROTOCOLS'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        expect(createdCounter, 4);
        expect(find.text('Hydrate 3L Water'), findsOneWidget);
        expect(find.text('Deep Focus Session'), findsOneWidget);
        expect(find.text('10k Daily Steps'), findsOneWidget);
        expect(find.text('Morning Mobility'), findsOneWidget);

        // 2. Numeric stepper increment (0/3 L -> 1/3 L)
        final increaseWater = find.bySemanticsLabel('Increase Hydrate 3L Water');
        expect(increaseWater, findsOneWidget);
        await tester.tap(increaseWater);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('1/3 L'), findsOneWidget);

        // 3. Timer start -> pause cleanly so no pending Timer remains
        final startTimer = find.bySemanticsLabel('Start Deep Focus Session');
        expect(startTimer, findsOneWidget);
        await tester.tap(startTimer);
        await tester.pump();
        final pauseTimer = find.bySemanticsLabel('Pause Deep Focus Session');
        expect(pauseTimer, findsOneWidget);
        await tester.tap(pauseTimer);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // 4. Boolean 1-tap completion -> triggers XP burst & level up overlay
        final booleanNode = find.bySemanticsLabel('10k Daily Steps, incomplete');
        expect(booleanNode, findsOneWidget);
        await tester.tap(booleanNode);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final container = ProviderScope.containerOf(
          tester.element(find.byType(QuickHabitsWindow)),
        );
        expect(container.read(systemFeedbackProvider).latestXpBurst?.amount, 20);
        expect(find.text('+20 EXP'), findsOneWidget);
        expect(find.byType(LevelUpOverlay), findsOneWidget);

        // 5. SystemStatsWindow renders stats + Discipline/Consistency
        expect(find.text('SYSTEM PARAMETERS'), findsOneWidget);
        expect(find.text('STR'), findsOneWidget);
        expect(find.text('END'), findsOneWidget);
        expect(find.text('AGI'), findsOneWidget);
        expect(find.text('VIT'), findsOneWidget);
        expect(find.text('DISCIPLINE'), findsOneWidget);
        expect(find.text('CONSISTENCY'), findsOneWidget);

        // Cleanly let SystemFeedbackOverlay auto-hide timer finish (2.4s)
        await tester.pump(const Duration(milliseconds: 2600));
      },
    );

    testWidgets(
      'DailyStatusSummaryCard renders condition chips and taps mood/energy updates',
      (WidgetTester tester) async {
        final storage = _FakeSecureStorageService();
        final apiClient = ApiClient(storage: storage);
        String savedMood = 'Good';
        int? savedEnergy;

        apiClient.dio.httpClientAdapter = _CallbackAdapter((options) async {
          if (options.path == '/api/habits') return _jsonResponse(const []);
          if (options.path == '/api/me/stats') {
            return _jsonResponse({'current_streak': 1, 'shields_remaining': 0});
          }
          if (options.path == '/api/progress' && options.method == 'GET') {
            return _jsonResponse({'entries': const []});
          }
          if (options.path.startsWith('/api/progress/') && options.method == 'GET') {
            return _jsonResponse({
              'id': 'p2',
              'date': '2026-12-07',
              'completed_habit_ids': const <String>[],
              'habit_logs': const <String, int>{},
              'learning_hours': 1.5,
              'mood': savedMood,
              if (savedEnergy != null) 'energy': savedEnergy,
              'sleep_quality': 4,
              'weight_kg': 72.5,
              'notes': 'Steady progression.',
            });
          }
          if (options.path.startsWith('/api/progress/') && options.method == 'PUT') {
            final body = Map<String, dynamic>.from(options.data as Map);
            savedMood = body['mood'] as String? ?? savedMood;
            savedEnergy = (body['energy'] as num?)?.toInt() ?? savedEnergy;
            return _jsonResponse({
              'entry': {
                'id': 'p2',
                'date': '2026-12-07',
                'completed_habit_ids': const <String>[],
                'habit_logs': const <String, int>{},
                'learning_hours': 1.5,
                'mood': savedMood,
                if (savedEnergy != null) 'energy': savedEnergy,
                'sleep_quality': 4,
                'weight_kg': 72.5,
                'notes': 'Steady progression.',
              },
              'xp': 100,
              'level': 2,
              'rank': 'E',
              'xp_into_level': 50,
              'xp_for_next_level': 150,
              'current_streak': 1,
              'shields_remaining': 0,
              'xp_gained': 0,
            });
          }
          return _jsonResponse({});
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStorageProvider.overrideWithValue(storage),
              apiClientProvider.overrideWithValue(apiClient),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: DailyStatusSummaryCard(),
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text("TODAY'S CONDITION"), findsOneWidget);
        expect(find.text('Sleep 4/5'), findsOneWidget);
        expect(find.text('72.5 kg'), findsOneWidget);
        expect(find.text('Focus 1.5h'), findsOneWidget);
        expect(find.text('Steady progression.'), findsOneWidget);

        await tester.tap(find.text('Great'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(savedMood, 'Great');

        await tester.tap(find.text('5'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(savedEnergy, 5);
        expect(find.text('5/5'), findsOneWidget);
      },
    );
  });
}
