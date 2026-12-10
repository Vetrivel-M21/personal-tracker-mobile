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
import 'package:personal_tracker_mobile/features/home/screens/home_screen.dart';
import 'package:personal_tracker_mobile/features/navigation/screens/main_nav_shell.dart';
import 'package:personal_tracker_mobile/features/path/models/ascension_models.dart';
import 'package:personal_tracker_mobile/features/path/screens/ascension_path_screen.dart';

class _OkAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = options.path.contains('/habits') || options.path.contains('/progress')
        ? '[]'
        : '{}';
    return ResponseBody.fromString(
      body,
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(UserModel user, AuthRepository repo, ApiClient client)
      : super(repo, client) {
    state = AuthState.authenticated(user);
  }

  @override
  Future<void> checkAuthStatus() async {}
}

UserModel _userWithXP(int xp) => UserModel(
      id: 'u1',
      username: 'athlete1',
      displayName: 'Athlete One',
      xp: xp,
      level: levelFromXP(xp),
      xpIntoLevel: 0,
      xpForNextLevel: 50,
      hasPassword: true,
      profilePrivate: false,
      hideHabits: false,
      referralCode: 'REF',
      isAdmin: false,
      needsProfileSetup: false,
      createdAt: '2026-01-01T00:00:00Z',
    );

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Ascension Path Models', () {
    test('tier boundaries, cap at 99, ETA math, and node states', () {
      expect(tierForLevel(1).rank, 'E');
      expect(tierForLevel(9).rank, 'E');
      expect(tierForLevel(10).rank, 'D');
      expect(tierForLevel(55).rank, 'S');
      expect(tierForLevel(89).rank, 'National');
      expect(tierForLevel(98).rank, 'Monarch');
      expect(tierForLevel(99).rank, 'Monarch');
      expect(levelFromXP(9999999), 99);

      expect(estimateDaysToLevel(10, 50, 100), 40);
      expect(estimateDaysToLevel(10, 50, 0), isNull);

      for (final lvl in [1, 9, 10, 55, 98, 99]) {
        expect(nodeStateForLevel(lvl, lvl), AscensionNodeState.current);
        if (lvl > 1) {
          expect(nodeStateForLevel(lvl - 1, lvl), AscensionNodeState.cleared);
        }
        if (lvl < 99) {
          expect(nodeStateForLevel(lvl + 1, lvl), AscensionNodeState.next);
        }
        if (lvl + 2 <= 99) {
          expect(nodeStateForLevel(lvl + 2, lvl), AscensionNodeState.locked);
        }
      }
    });
  });

  group('Home Redesign & 5-Tab Navigation', () {
    List<Override> overridesForXP(int xp) {
      final storage = SecureStorageService();
      final client = ApiClient(storage: storage)..dio.httpClientAdapter = _OkAdapter();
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
          (ref) => _FakeAuthNotifier(_userWithXP(xp), repo, client),
        ),
      ];
    }

    testWidgets('HomeScreen renders 3 blocks and ONE primary button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: overridesForXP(4050), // Level 10
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SYSTEM ONLINE'), findsOneWidget);
      expect(find.text('STATUS WINDOW'), findsOneWidget);
      expect(find.text('DAILY PROTOCOLS'), findsOneWidget);
      expect(find.text('START QUEST'), findsOneWidget);
      expect(find.text('NEXT ON THE PATH'), findsOneWidget);
    });

    testWidgets('MainNavShell shows Home | Plan | Path | Arena | Me',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: overridesForXP(0),
          child: const MaterialApp(home: MainNavShell()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Plan'), findsOneWidget);
      expect(find.text('Path'), findsOneWidget);
      expect(find.text('Arena'), findsOneWidget);
      expect(find.text('Me'), findsOneWidget);

      await tester.tap(find.text('Path'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(AscensionPathScreen), findsOneWidget);
    });
  });
}
