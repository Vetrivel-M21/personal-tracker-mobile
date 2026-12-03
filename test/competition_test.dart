import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_tracker_mobile/core/config/feature_flags_provider.dart';
import 'package:personal_tracker_mobile/core/network/api_client.dart';
import 'package:personal_tracker_mobile/core/storage/secure_storage_service.dart';
import 'package:personal_tracker_mobile/data/models/competition_models.dart';
import 'package:personal_tracker_mobile/data/models/user_model.dart';
import 'package:personal_tracker_mobile/features/competition/screens/leaderboard_screen.dart';
import 'package:personal_tracker_mobile/features/competition/screens/submit_attempt_screen.dart';
import 'package:personal_tracker_mobile/features/onboarding/screens/location_setup_screen.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return ProviderScope(
      overrides: [
        featureFlagsProvider.overrideWith(
          (ref) => FeatureFlagsNotifier(
            apiClient: ApiClient(storage: SecureStorageService()),
            storage: SecureStorageService(),
            autoLoad: false,
          )..state = const FeatureFlags(competition: true, aiCounter: true),
        ),
      ],
      child: MaterialApp(
        home: child,
      ),
    );
  }

  group('Global Location & Competition Models', () {
    test('UserModel parses global location fields and legacy read-only fields', () {
      final json = {
        'id': 'u1',
        'display_name': 'Alex',
        'xp': 1200,
        'level': 4,
        'xp_into_level': 200,
        'xp_for_next_level': 500,
        'has_password': true,
        'profile_private': false,
        'hide_habits': false,
        'country_code': 'DE',
        'region': 'Bavaria',
        'city': 'Munich',
        'location_visible': false,
        'referral_code': 'ALEX99',
        'is_admin': false,
        'created_at': '2026-01-01T00:00:00Z',
      };

      final user = UserModel.fromJson(json);
      expect(user.countryCode, equals('DE'));
      expect(user.region, equals('Bavaria'));
      expect(user.city, equals('Munich'));
      expect(user.locationVisible, isFalse);
      expect(user.locationDisplay, equals('Munich, Bavaria, DE'));
    });

    test('AttemptModel correctly parses JSON and status getters work', () {
      final json = {
        'id': 'att_1',
        'user_id': 'usr_1',
        'exercise': 'pushup',
        'reps': 45,
        'proof_type': 'video',
        'video_url': 'https://youtube.com/shorts/123',
        'status': 'verified',
        'created_at': '2026-04-12T10:00:00Z',
      };

      final attempt = AttemptModel.fromJson(json);
      expect(attempt.id, equals('att_1'));
      expect(attempt.exercise, equals('pushup'));
      expect(attempt.reps, equals(45));
      expect(attempt.isVerified, isTrue);
      expect(attempt.isPending, isFalse);
      expect(attempt.isRejected, isFalse);
    });

    test('LeaderboardEntryModel parses global location and formats locationLabel', () {
      final json = {
        'rank': 1,
        'user_id': 'usr_1',
        'display_name': 'Ravi Kumar',
        'username': 'ravi_fit',
        'country_code': 'CA',
        'region': 'Ontario',
        'city': 'Toronto',
        'best_reps': 72,
      };

      final entry = LeaderboardEntryModel.fromJson(json);
      expect(entry.rank, equals(1));
      expect(entry.displayName, equals('Ravi Kumar'));
      expect(entry.bestReps, equals(72));
      expect(entry.locationLabel, equals('Toronto, Ontario, CA'));
    });

    test('LeaderboardResponseModel parses entries and caller myRank', () {
      final json = {
        'exercise': 'pushup',
        'scope': 'global',
        'period': 'week',
        'total': 1,
        'page': 1,
        'page_size': 50,
        'limit': 50,
        'offset': 0,
        'entries': [
          {
            'rank': 1,
            'user_id': 'usr_1',
            'display_name': 'Athlete A',
            'username': 'ath_a',
            'country_code': 'US',
            'region': 'California',
            'city': 'San Francisco',
            'best_reps': 70,
          }
        ],
        'my_rank': {
          'rank': 1,
          'user_id': 'usr_1',
          'display_name': 'Athlete A',
          'username': 'ath_a',
          'country_code': 'US',
          'region': 'California',
          'city': 'San Francisco',
          'best_reps': 70,
        }
      };

      final resp = LeaderboardResponseModel.fromJson(json);
      expect(resp.exercise, equals('pushup'));
      expect(resp.scope, equals('global'));
      expect(resp.period, equals('week'));
      expect(resp.total, equals(1));
      expect(resp.entries.length, equals(1));
      expect(resp.myRank, isNotNull);
      expect(resp.myRank!.rank, equals(1));
    });
  });

  group('Phase 4 Screen Layout and Responsive Tests (360px)', () {
    testWidgets('LocationSetupScreen renders skippable global form without defaults or overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestableWidget(const LocationSetupScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.text('SET YOUR TERRITORY'), findsOneWidget);
      expect(find.text('Select Country'), findsOneWidget);
      expect(find.text('REGION / STATE'), findsOneWidget);
      expect(find.text('CITY'), findsOneWidget);
      expect(find.text('Show my location on leaderboards'), findsOneWidget);
      expect(find.text('Skip for now'), findsOneWidget);
      expect(find.text('ENTER ARENA'), findsOneWidget);
    });

    testWidgets('LeaderboardScreen shows Global default and disabled location prompt',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestableWidget(const LeaderboardScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.text('ARENA LEADERBOARD'), findsOneWidget);
      expect(find.text('PUSH-UPS'), findsOneWidget);
      expect(find.text('PULL-UPS'), findsOneWidget);
      expect(find.text('Global'), findsOneWidget);
      expect(find.text('Set your location to see this'), findsOneWidget);
    });

    testWidgets('SubmitAttemptScreen rep counter and stepper work properly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestableWidget(const SubmitAttemptScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.text('POST MAX-REP ATTEMPT'), findsOneWidget);
      expect(find.text('25'), findsOneWidget);

      final plus5Finder = find.text('+5');
      expect(plus5Finder, findsOneWidget);
      await tester.tap(plus5Finder);
      await tester.pump();

      expect(find.text('30'), findsOneWidget);
    });
  });
}
