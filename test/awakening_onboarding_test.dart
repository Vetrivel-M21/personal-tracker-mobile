import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:personal_tracker_mobile/core/network/api_client.dart';
import 'package:personal_tracker_mobile/core/storage/secure_storage_service.dart';
import 'package:personal_tracker_mobile/data/models/user_model.dart';
import 'package:personal_tracker_mobile/data/repositories/auth_repository.dart';
import 'package:personal_tracker_mobile/features/auth/providers/auth_provider.dart';
import 'package:personal_tracker_mobile/features/onboarding/screens/awakening_onboarding_screen.dart';
import 'package:personal_tracker_mobile/features/onboarding/services/onboarding_service.dart';

class _DraftStorage extends SecureStorageService {
  String? draftJson;

  @override
  Future<void> saveOnboardingDraftJson(String json) async {
    draftJson = json;
  }

  @override
  Future<String?> getOnboardingDraftJson() async => draftJson;

  @override
  Future<void> clearOnboardingDraft() async {
    draftJson = null;
  }

  @override
  Future<String?> getAccessToken() async => 'token';

  @override
  Future<String?> getRefreshToken() async => 'refresh';
}

class _CallRecordingAdapter implements HttpClientAdapter {
  final List<String> calls = [];
  final ResponseBody Function(RequestOptions) onRequest;

  _CallRecordingAdapter(this.onRequest);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    return onRequest(options);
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

UserModel _user() => const UserModel(
      id: 'u1',
      username: 'athlete1',
      displayName: 'Athlete One',
      xp: 0,
      level: 1,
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

  Widget wrap(Widget child, _DraftStorage storage, ApiClient client) {
    final repo = AuthRepository(apiClient: client, storage: storage);
    return ProviderScope(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        apiClientProvider.overrideWithValue(client),
        authNotifierProvider.overrideWith(
          (ref) => _FakeAuthNotifier(_user(), repo, client),
        ),
      ],
      child: MaterialApp(home: child),
    );
  }

  testWidgets('resumes saved draft step and allows skipping body profile',
      (WidgetTester tester) async {
    final storage = _DraftStorage()
      ..draftJson = jsonEncode(
        const OnboardingDraft(step: 1, displayName: 'Athlete One').toJson(),
      );
    final client = ApiClient(storage: storage);

    await tester.pumpWidget(
      wrap(const AwakeningOnboardingScreen(), storage, client),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Scanning body profile.'), findsOneWidget);
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Age of the Awakened?'), findsOneWidget);
  });

  testWidgets('blocks under-13 DOB kindly', (WidgetTester tester) async {
    final now = DateTime.now();
    final tooYoung = '${now.year - 10}-01-01';
    final storage = _DraftStorage()
      ..draftJson = jsonEncode(
        OnboardingDraft(step: 2, dateOfBirth: tooYoung).toJson(),
      );
    final client = ApiClient(storage: storage);

    await tester.pumpWidget(
      wrap(const AwakeningOnboardingScreen(), storage, client),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(
      find.text('You must be at least 13 years old to use this app.'),
      findsOneWidget,
    );
  });

  testWidgets('records consent before health check and routes red flags to caution',
      (WidgetTester tester) async {
    final storage = _DraftStorage()
      ..draftJson = jsonEncode(
        const OnboardingDraft(step: 7, displayName: 'Athlete One').toJson(),
      );
    final adapter = _CallRecordingAdapter((options) {
      if (options.path == '/api/me/consent') {
        return ResponseBody.fromString(
          jsonEncode({'consent_version': 'v1.0', 'consent_at': '2026-12-02T00:00:00Z'}),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      }
      if (options.path == '/api/plans/generate') {
        return ResponseBody.fromString(
          jsonEncode({
            'name': 'Gentle Starter Plan',
            'split_type': 'starter',
            'is_starter_plan': true,
            'caution_message': 'Check with your doctor',
            'days': [
              {'weekday': 1, 'name': 'Gentle Starter Protocol', 'is_rest': false, 'exercises': []},
            ],
          }),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      }
      return ResponseBody.fromString(
        '{}',
        200,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
    });
    final client = ApiClient(storage: storage)..dio.httpClientAdapter = adapter;

    await tester.pumpWidget(
      wrap(const AwakeningOnboardingScreen(), storage, client),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('I understand and consent'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(adapter.calls, contains('POST /api/me/consent'));
    expect(find.text('Integrity check: injuries or health issues?'), findsOneWidget);

    await tester.tap(find.text('Heart / blood pressure condition'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));

    expect(
      find.text(
        'Caution advised. Please get a doctor\'s go-ahead before hard training. A gentle starter protocol is ready.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Continue to Plan'));
    await tester.pumpAndSettle();

    expect(adapter.calls.indexOf('POST /api/me/consent'),
        lessThan(adapter.calls.indexOf('PUT /api/me/profile')));
    expect(find.text('Gentle Starter Plan'), findsOneWidget);
  });
}
