import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:personal_tracker_mobile/core/config/feature_flags_provider.dart';
import 'package:personal_tracker_mobile/core/network/api_client.dart';
import 'package:personal_tracker_mobile/core/storage/secure_storage_service.dart';
import 'package:personal_tracker_mobile/data/models/user_model.dart';
import 'package:personal_tracker_mobile/data/repositories/auth_repository.dart';
import 'package:personal_tracker_mobile/features/auth/providers/auth_provider.dart';
import 'package:personal_tracker_mobile/features/competition/screens/arena_coming_soon_screen.dart';
import 'package:personal_tracker_mobile/features/competition/screens/leaderboard_screen.dart';
import 'package:personal_tracker_mobile/features/competition/screens/submit_attempt_screen.dart';
import 'package:personal_tracker_mobile/features/counter/screens/ai_counter_screen.dart';
import 'package:personal_tracker_mobile/features/home/screens/home_screen.dart';
import 'package:personal_tracker_mobile/features/navigation/screens/main_nav_shell.dart';
import 'package:personal_tracker_mobile/features/onboarding/screens/location_setup_screen.dart';
import 'package:personal_tracker_mobile/features/profile/screens/profile_screen.dart';
import 'package:personal_tracker_mobile/main.dart';

class _FakeStorage extends SecureStorageService {
  final Map<String, String> _store = {};

  @override
  Future<void> saveFeatureFlagsJson(String json) async {
    _store['flags'] = json;
  }

  @override
  Future<String?> getFeatureFlagsJson() async => _store['flags'];

  @override
  Future<String?> getAccessToken() async => 'fake-token';

  @override
  Future<String?> getRefreshToken() async => 'fake-refresh';
}

class _FakeAdapter implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions options) handler;
  _FakeAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }
}

UserModel _testUser({bool arenaWaitlist = false}) => UserModel(
      id: 'u1',
      username: 'athlete1',
      displayName: 'Athlete One',
      xp: 120,
      level: 2,
      xpIntoLevel: 20,
      xpForNextLevel: 100,
      hasPassword: true,
      profilePrivate: false,
      hideHabits: false,
      referralCode: 'REF123',
      isAdmin: false,
      needsProfileSetup: false,
      arenaWaitlist: arenaWaitlist,
      createdAt: '2026-01-01T00:00:00Z',
    );

class _FakeAuthNotifier extends AuthNotifier {
  final void Function(bool)? onUpdateWaitlist;

  _FakeAuthNotifier(
    UserModel user,
    AuthRepository repo,
    ApiClient client, {
    this.onUpdateWaitlist,
  }) : super(repo, client) {
    state = AuthState.authenticated(user);
  }

  @override
  Future<void> checkAuthStatus() async {}

  @override
  Future<bool> updateArenaWaitlist(bool enabled) async {
    onUpdateWaitlist?.call(enabled);
    return super.updateArenaWaitlist(enabled);
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('FeatureFlagsNotifier', () {
    test('defaults to all OFF when /api/config/features fetch fails', () async {
      final storage = _FakeStorage();
      final client = ApiClient(storage: storage);
      client.dio.httpClientAdapter = _FakeAdapter((_) {
        throw DioException(
          requestOptions: RequestOptions(path: '/api/config/features'),
          type: DioExceptionType.connectionError,
        );
      });

      final notifier = FeatureFlagsNotifier(
        apiClient: client,
        storage: storage,
        autoLoad: false,
      );

      await notifier.load();
      expect(notifier.state.competition, isFalse);
      expect(notifier.state.aiCounter, isFalse);
    });
  });

  group('Gating when FEATURE_COMPETITION is OFF', () {
    List<Override> offOverrides({
      UserModel? user,
      ApiClient? customClient,
      void Function(bool)? onWaitlist,
    }) {
      final storage = _FakeStorage();
      final client = customClient ??
          (ApiClient(storage: storage)
            ..dio.httpClientAdapter = _FakeAdapter((options) {
              final path = options.path;
              final body = path.contains('/habits') || path.contains('/progress')
                  ? '[]'
                  : '{}';
              return ResponseBody.fromString(
                body,
                200,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              );
            }));
      final repo = AuthRepository(apiClient: client, storage: storage);
      final testUser = user ?? _testUser();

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
          (ref) => _FakeAuthNotifier(
            testUser,
            repo,
            client,
            onUpdateWaitlist: onWaitlist,
          ),
        ),
      ];
    }

    testWidgets('AuraApp goes straight to MainNavShell without LocationSetupScreen',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: offOverrides(),
          child: const AuraApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(MainNavShell), findsOneWidget);
      expect(find.byType(LocationSetupScreen), findsNothing);
    });

    testWidgets('MainNavShell hides center Challenge button and shows ArenaComingSoonScreen on Arena tab',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: offOverrides(),
          child: const MaterialApp(home: MainNavShell()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Start Challenge'), findsNothing);
      await tester.tap(find.text('Arena'));
      await tester.pumpAndSettle();

      expect(find.byType(ArenaComingSoonScreen), findsOneWidget);
      expect(
        find.text(
          'Regional push-up and pull-up challenges are coming. We\'re building it carefully so scores are fair.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('HomeScreen hides challenge, territory, rank, and AI Rep Camera when OFF',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: offOverrides(),
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start Challenge'), findsNothing);
      expect(find.text('TERRITORY RANK'), findsNothing);
      expect(find.text('BEST REPS'), findsNothing);
      expect(find.text('LOCAL TERRITORY'), findsNothing);
      expect(find.text('Set your location'), findsNothing);
      expect(find.text('AI Rep Camera'), findsNothing);
      expect(find.text('START QUEST'), findsOneWidget);
    });

    testWidgets('ProfileScreen hides location editor and leaderboard achievements when OFF',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: offOverrides(),
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ASSIGNED TERRITORY'), findsNothing);
      expect(find.text('First Blood'), findsNothing);
      expect(find.text('Centurion Reps'), findsNothing);
      expect(find.text('Territory Elite'), findsNothing);
      expect(find.text('Iron Will'), findsOneWidget);
    });

    testWidgets('Direct LeaderboardScreen, SubmitAttemptScreen, and AiCounterScreen route to ArenaComingSoonScreen when OFF',
        (WidgetTester tester) async {
      for (final screen in const [
        LeaderboardScreen(),
        SubmitAttemptScreen(),
        AiCounterScreen(),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: offOverrides(),
            child: MaterialApp(home: screen),
          ),
        );
        await tester.pump();
        expect(find.byType(ArenaComingSoonScreen), findsOneWidget);
      }
    });

    testWidgets('ArenaComingSoonScreen toggle calls PUT /api/me/preferences',
        (WidgetTester tester) async {
      final storage = _FakeStorage();
      final client = ApiClient(storage: storage);
      String? capturedMethod;
      String? capturedPath;
      Map<String, dynamic>? capturedBody;

      client.dio.httpClientAdapter = _FakeAdapter((options) {
        capturedMethod = options.method;
        capturedPath = options.path;
        if (options.data is Map<String, dynamic>) {
          capturedBody = options.data as Map<String, dynamic>;
        }
        return ResponseBody.fromString(
          jsonEncode({'arena_waitlist': true}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: offOverrides(customClient: client),
          child: const MaterialApp(home: ArenaComingSoonScreen()),
        ),
      );
      await tester.pump();

      final toggle = find.text('Tell me when Arena opens');
      expect(toggle, findsOneWidget);
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(capturedMethod, equals('PUT'));
      expect(capturedPath, equals('/api/me/preferences'));
      expect(capturedBody, equals({'arena_waitlist': true}));
    });
  });
}
