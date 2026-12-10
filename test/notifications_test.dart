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
import 'package:personal_tracker_mobile/features/notifications/models/notification_preferences.dart';
import 'package:personal_tracker_mobile/features/notifications/screens/notification_settings_screen.dart';

class _FakeStorage implements SecureStorageService {
  @override
  Future<String?> getAccessToken() async => 'token';

  @override
  Future<String?> getRefreshToken() async => 'refresh';

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}

  @override
  Future<void> saveUserId(String userId) async {}

  @override
  Future<String?> getUserId() async => 'u1';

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

class _NotifAdapter implements HttpClientAdapter {
  Map<String, dynamic> storedPrefs =
      const NotificationPreferences().toJson();
  bool putCalled = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Object payload = {};
    if (options.path == '/api/me/notifications/preferences') {
      if (options.method == 'PUT') {
        putCalled = true;
        storedPrefs = Map<String, dynamic>.from(options.data as Map);
      }
      payload = storedPrefs;
    } else if (options.path == '/api/workouts/splits') {
      payload = const [];
    } else if (options.path == '/api/workouts/sessions') {
      payload = const [];
    }
    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('NotificationPreferences serializes and updates immutably', () {
    const prefs = NotificationPreferences();
    expect(prefs.morningWakeupTime, '07:30');
    expect(prefs.workoutReminderTime, '18:00');
    expect(prefs.quietStart, '22:30');

    final updated = prefs.copyWith(
      morningWakeupTime: '06:45',
      streakAlertEnabled: false,
    );
    final roundTrip = NotificationPreferences.fromJson(updated.toJson());
    expect(roundTrip.morningWakeupTime, '06:45');
    expect(roundTrip.streakAlertEnabled, isFalse);
    expect(roundTrip.workoutReminderTime, '18:00');
  });

  testWidgets('NotificationSettingsScreen renders schedule tiles and saves toggle',
      (WidgetTester tester) async {
    final storage = _FakeStorage();
    final apiClient = ApiClient(storage: storage);
    final adapter = _NotifAdapter();
    apiClient.dio.httpClientAdapter = adapter;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          apiClientProvider.overrideWithValue(apiClient),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const NotificationSettingsScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('System Notifications'), findsOneWidget);
    expect(find.text('Morning Wakeup Briefing'), findsOneWidget);
    expect(find.text('Training Session Reminder'), findsOneWidget);
    expect(find.text('Daily Protocols Sweep'), findsOneWidget);
    expect(find.text('Streak-at-Risk Guard'), findsOneWidget);
    expect(find.text('SEND TEST SYSTEM ALERT'), findsOneWidget);

    final switches = find.byType(Switch);
    expect(switches, findsWidgets);
    await tester.tap(switches.at(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(adapter.putCalled, isTrue);
    expect(adapter.storedPrefs['morning_wakeup_enabled'], isFalse);
  });
}
