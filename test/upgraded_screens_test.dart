import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:personal_tracker_mobile/core/config/feature_flags_provider.dart';
import 'package:personal_tracker_mobile/core/network/api_client.dart';
import 'package:personal_tracker_mobile/core/storage/secure_storage_service.dart';
import 'package:personal_tracker_mobile/core/theme/app_colors.dart';
import 'package:personal_tracker_mobile/core/theme/app_icons.dart';
import 'package:personal_tracker_mobile/core/theme/app_theme.dart';
import 'package:personal_tracker_mobile/data/models/user_model.dart';
import 'package:personal_tracker_mobile/data/repositories/auth_repository.dart';
import 'package:personal_tracker_mobile/features/auth/providers/auth_provider.dart';
import 'package:personal_tracker_mobile/features/habits/models/daily_progress.dart';
import 'package:personal_tracker_mobile/features/habits/models/streak_stats.dart';
import 'package:personal_tracker_mobile/features/habits/providers/habits_provider.dart';
import 'package:personal_tracker_mobile/features/home/screens/home_screen.dart';
import 'package:personal_tracker_mobile/features/path/models/ascension_models.dart';
import 'package:personal_tracker_mobile/features/path/screens/ascension_path_screen.dart';
import 'package:personal_tracker_mobile/features/path/widgets/ascension_node_sheet.dart';
import 'package:personal_tracker_mobile/features/profile/screens/delete_account_screen.dart';
import 'package:personal_tracker_mobile/features/profile/screens/me_hub_screen.dart';
import 'package:personal_tracker_mobile/features/profile/screens/privacy_policy_screen.dart';
import 'package:personal_tracker_mobile/features/profile/screens/profile_screen.dart';
import 'package:personal_tracker_mobile/widgets/empty_state.dart';
import 'package:personal_tracker_mobile/widgets/skeleton_loader.dart';
import 'package:personal_tracker_mobile/widgets/stat_card.dart';
import 'package:personal_tracker_mobile/widgets/week_consistency_strip.dart';

class _FakeStorage extends SecureStorageService {
  final Map<String, String> _store = {};

  @override
  Future<void> saveFeatureFlagsJson(String json) async => _store['flags'] = json;

  @override
  Future<String?> getFeatureFlagsJson() async => _store['flags'];

  @override
  Future<String?> getAccessToken() async => 'fake-token';

  @override
  Future<String?> getRefreshToken() async => 'fake-refresh';

  @override
  Future<void> clearAll() async => _store.clear();
}

class _TestAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    String body = '{}';
    if (options.path.endsWith('/habits')) {
      body = '[]';
    } else if (options.path == '/api/progress') {
      body = jsonEncode({'entries': [], 'total': 0});
    } else if (options.path.contains('/api/progress/')) {
      body = jsonEncode({
        'id': '',
        'date': '2026-12-05',
        'completed_habit_ids': [],
        'learning_hours': 0.0,
        'mood': 'Good',
        'notes': '',
      });
    } else if (options.path.contains('/api/me/stats')) {
      body = jsonEncode({'streak': {'current_streak': 7, 'shields_remaining': 2}});
    } else if (options.path.contains('/api/quests/today')) {
      body = jsonEncode({
        'id': 'q1',
        'user_id': 'u1',
        'quest_date': '2026-12-05',
        'rank': 'D',
        'status': 'pending',
        'title': 'Morning Conditioning Trial',
        'description': 'Complete your daily conditioning set.',
        'reward_xp': 120,
        'items': [
          {
            'id': 'i1',
            'quest_id': 'q1',
            'description': 'Push-ups',
            'target_count': 30,
            'current_count': 0,
            'unit': 'reps',
            'stat_type': 'STR',
            'is_completed': false,
          }
        ],
      });
    }
    return ResponseBody.fromString(
      body,
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(
    AuthState initialState,
    AuthRepository repo,
    ApiClient client,
  ) : super(repo, client) {
    state = initialState;
  }

  @override
  Future<void> checkAuthStatus() async {}
}

UserModel _sampleUser({
  int xp = 4050,
  String displayName = 'அருண் குமார்',
}) =>
    UserModel(
      id: 'u1',
      username: 'arun_hunter',
      displayName: displayName,
      xp: xp,
      level: levelFromXP(xp),
      xpIntoLevel: 0,
      xpForNextLevel: 5000,
      hasPassword: true,
      profilePrivate: false,
      hideHabits: false,
      referralCode: 'AURA01',
      isAdmin: false,
      hasActivePlan: true,
      onboardingCompleted: true,
      createdAt: '2026-01-01T00:00:00Z',
    );

List<Override> _buildOverrides({required AuthState authState}) {
  final storage = _FakeStorage();
  final client = ApiClient(storage: storage)
    ..dio.httpClientAdapter = _TestAdapter();
  final repo = AuthRepository(apiClient: client, storage: storage);
  return [
    secureStorageProvider.overrideWithValue(storage),
    apiClientProvider.overrideWithValue(client),
    featureFlagsProvider.overrideWith(
      (ref) => FeatureFlagsNotifier(
        apiClient: client,
        storage: storage,
        autoLoad: false,
      )..state = FeatureFlags.allOff,
    ),
    authNotifierProvider.overrideWith(
      (ref) => _FakeAuthNotifier(authState, repo, client),
    ),
  ];
}

Widget _wrapTinyScaled({
  required Widget child,
  double textScale = 1.3,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 740),
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: child,
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('HabitsState 7-day consistency builder', () {
    test('marks done, missed, today, and future days accurately', () {
      // Wednesday 2026-12-02 (Mon=30, Tue=01, Wed=02, Thu..Sun=future)
      final wednesday = DateTime(2026, 12, 2);
      final state = HabitsState(
        isLoading: false,
        habits: const [],
        todayProgress: DailyProgress.empty('2026-12-02'),
        weekProgressByDate: {
          '2026-11-30': const DailyProgress(
            id: 'p1',
            date: '2026-11-30',
            completedHabitIds: ['h1'],
            learningHours: 0,
            mood: 'Good',
            notes: '',
          ),
        },
        streakStats: const StreakStats(currentStreak: 1, shieldsRemaining: 1),
        isSavingProgress: false,
      );

      final entries = state.buildCurrentWeekEntries(nowOverride: wednesday);
      expect(entries.length, 7);
      expect(entries[0].status, WeekDayStatus.done); // Mon
      expect(entries[1].status, WeekDayStatus.missed); // Tue
      expect(entries[2].status, WeekDayStatus.today); // Wed (pending)
      expect(entries[2].isToday, isTrue);
      expect(entries[3].status, WeekDayStatus.future); // Thu
      expect(entries[6].status, WeekDayStatus.future); // Sun
    });
  });

  group('Upgraded Screens Accessibility & Layout', () {
    testWidgets(
        'HomeScreen renders at 360px, 1.3x scale, Tamil text, reduce-motion without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: _buildOverrides(
            authState: AuthState.authenticated(_sampleUser(xp: 4050)),
          ),
          child: _wrapTinyScaled(
            disableAnimations: true,
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('950 XP to Level 11'), findsOneWidget);
      expect(find.text('BEGIN TRIAL'), findsOneWidget);
      expect(find.text('NEXT ON THE PATH'), findsOneWidget);
      expect(find.byType(WeekConsistencyStrip), findsOneWidget);

      // Flame is gold on 7-day milestone streak
      final headerFlame = tester.widget<Icon>(
        find.byIcon(AppIcons.flame).first,
      );
      expect(headerFlame.color, AppColors.gold);

      // Verify animations ON also settle cleanly at 360px + 1.3x
      await tester.pumpWidget(
        ProviderScope(
          overrides: _buildOverrides(
            authState: AuthState.authenticated(_sampleUser(xp: 4050)),
          ),
          child: _wrapTinyScaled(
            disableAnimations: false,
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen shows SkeletonLoader when loading', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('home-loading'),
          overrides: _buildOverrides(authState: const AuthState.loading()),
          child: _wrapTinyScaled(
            disableAnimations: true,
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonLoader), findsWidgets);
    });

    testWidgets('HomeScreen shows EmptyState on auth error', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('home-error'),
          overrides: _buildOverrides(
            authState: const AuthState.error('Network offline'),
          ),
          child: _wrapTinyScaled(
            disableAnimations: true,
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('AscensionPathScreen renders tower, YOU ARE HERE, and node sheet',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: _buildOverrides(
            authState: AuthState.authenticated(_sampleUser(xp: 4050)),
          ),
          child: _wrapTinyScaled(
            disableAnimations: true,
            child: const AscensionPathScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Ascension Path'), findsOneWidget);
      expect(find.text('YOU ARE HERE'), findsWidgets);

      await tester.tap(find.text('Level 10 • Milestone').first);
      await tester.pumpAndSettle();
      expect(find.text('REMAINING XP'), findsOneWidget);
      expect(find.text('ETA AT PACE'), findsOneWidget);
      expect(find.text('CURRENT FLOOR'), findsOneWidget);

      // Dismiss sheet, tap Ascended rail chip to scroll away, verify Jump button appears
      Navigator.of(tester.element(find.text('REMAINING XP'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(TowerRankRail),
          matching: find.text('ASC'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Jump to my level'), findsOneWidget);
    });

    testWidgets('MeHubScreen renders grouped sections, 3 StatCards, and disclaimer at 1.3x',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: _buildOverrides(
            authState: AuthState.authenticated(_sampleUser(xp: 4050)),
          ),
          child: _wrapTinyScaled(
            disableAnimations: true,
            child: const MeHubScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(StatCard), findsNWidgets(3));
      expect(find.text('TRAINING'), findsOneWidget);
      expect(find.text('DISCIPLINE'), findsOneWidget);
      expect(find.text('SOCIAL'), findsOneWidget);
      expect(find.text('ACCOUNT'), findsOneWidget);
      expect(find.text('Aura Fitness • v1.0.0'), findsOneWidget);
      expect(
        find.text(
          'Not medical advice. Consult a professional before starting an exercise program.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'ProfileScreen shows Privacy Policy and Delete Account and both screens show armssinfotect@gmail.com',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: _buildOverrides(
            authState: AuthState.authenticated(_sampleUser(xp: 4050)),
          ),
          child: _wrapTinyScaled(
            disableAnimations: true,
            child: const ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Delete Account'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _buildOverrides(
            authState: AuthState.authenticated(_sampleUser(xp: 4050)),
          ),
          child: _wrapTinyScaled(
            disableAnimations: true,
            child: const PrivacyPolicyScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Last updated: 5 December 2026'), findsOneWidget);
      expect(find.text('armssinfotect@gmail.com'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _buildOverrides(
            authState: AuthState.authenticated(_sampleUser(xp: 4050)),
          ),
          child: _wrapTinyScaled(
            disableAnimations: true,
            child: const DeleteAccountScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Support: armssinfotect@gmail.com'), findsOneWidget);
      expect(find.text('Permanently Delete Account'), findsOneWidget);
    });
  });
}

