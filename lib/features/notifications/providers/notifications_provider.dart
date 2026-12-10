import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../workouts/providers/workouts_provider.dart';
import '../models/notification_preferences.dart';
import '../services/notification_api_service.dart';
import '../services/notification_engine.dart';

final notificationApiServiceProvider = Provider<NotificationApiService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return NotificationApiService(apiClient: apiClient);
});

class NotificationsState {
  final bool isLoading;
  final bool isSaving;
  final bool permissionGranted;
  final NotificationPreferences preferences;
  final String? lastToken;
  final String? errorMessage;

  const NotificationsState({
    this.isLoading = false,
    this.isSaving = false,
    this.permissionGranted = true,
    this.preferences = const NotificationPreferences(),
    this.lastToken,
    this.errorMessage,
  });

  NotificationsState copyWith({
    bool? isLoading,
    bool? isSaving,
    bool? permissionGranted,
    NotificationPreferences? preferences,
    String? lastToken,
    String? errorMessage,
  }) {
    return NotificationsState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      permissionGranted: permissionGranted ?? this.permissionGranted,
      preferences: preferences ?? this.preferences,
      lastToken: lastToken ?? this.lastToken,
      errorMessage: errorMessage,
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  final NotificationApiService _api;
  final Ref _ref;
  StreamSubscription<String>? _tokenSub;
  bool _syncedForSession = false;

  NotificationsNotifier(this._api, this._ref)
      : super(const NotificationsState());

  @override
  void dispose() {
    _tokenSub?.cancel();
    super.dispose();
  }

  Future<void> syncAfterLogin() async {
    if (_syncedForSession && state.lastToken != null) return;
    _syncedForSession = true;

    state = state.copyWith(isLoading: true, errorMessage: null);
    final engine = NotificationEngine.instance;
    await engine.initialize();
    final enabled = await engine.areNotificationsEnabled();

    try {
      final prefs = await _api.getPreferences();
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        permissionGranted: enabled,
        preferences: prefs,
      );

      final tzName = engine.localTimezone;
      if (tzName.isNotEmpty) {
        unawaited(_api.syncTimezone(tzName));
      }

      await _ensureTokenRegistered();

      _tokenSub ??= engine.onTokenRefresh.listen((newToken) {
        if (newToken.isNotEmpty && mounted) {
          state = state.copyWith(lastToken: newToken);
          unawaited(_api.registerDeviceToken(fcmToken: newToken));
        }
      });

      await _rescheduleLocal(prefs);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        permissionGranted: enabled,
        errorMessage: e.toString(),
      );
    }
  }

  Future<String?> _ensureTokenRegistered() async {
    if (!_ref.read(authNotifierProvider).isAuthenticated) {
      return 'Not authenticated';
    }
    final token = await NotificationEngine.instance.getFcmToken();
    if (!mounted) return null;
    if (token == null || token.isEmpty) {
      return 'Could not obtain FCM token on this device (check Firebase setup / Play Services).';
    }
    state = state.copyWith(lastToken: token);
    try {
      await _api.registerDeviceToken(fcmToken: token);
      return null;
    } catch (e) {
      return 'Token registration failed: ${e.toString().replaceFirst('Exception: ', '')}';
    }
  }

  Future<void> onLogout() async {
    _syncedForSession = false;
    final tok = state.lastToken;
    if (tok != null && tok.isNotEmpty) {
      await _api.deleteDeviceToken(tok);
    }
  }

  Future<bool> requestPermissions() async {
    await NotificationEngine.instance.initialize();
    final granted = await NotificationEngine.instance.requestPermissions();
    if (!mounted) return granted;
    state = state.copyWith(permissionGranted: granted);
    if (granted) {
      await _ensureTokenRegistered();
      await _rescheduleLocal(state.preferences);
    }
    return granted;
  }

  Future<bool> savePreferences(NotificationPreferences next) async {
    state = state.copyWith(isSaving: true, errorMessage: null);
    try {
      final saved = await _api.updatePreferences(next);
      state = state.copyWith(isSaving: false, preferences: saved);
      await _rescheduleLocal(saved);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<String> sendTestAlert() async {
    final engine = NotificationEngine.instance;
    await engine.showImmediate(
      id: 9001,
      title: 'SYSTEM ALERT ACTIVE',
      body: 'Local and System notifications are working on this device.',
      payload: {'route': 'home', 'type': 'test'},
    );

    final regErr = await _ensureTokenRegistered();
    if (regErr != null) {
      return 'Local alert shown. $regErr';
    }

    try {
      final res = await _api.sendTestPush();
      final sent = res['sent'] as int? ?? 0;
      final fcmConfigured = res['fcm_configured'] as bool? ?? false;
      final warning = res['warning'] as String?;
      if (sent > 0) {
        return 'Local alert shown + FCM push sent ($sent device).';
      }
      if (!fcmConfigured) {
        return 'Local alert shown. Remote FCM requires FIREBASE_CREDENTIALS on server.';
      }
      if (warning != null && warning.isNotEmpty) {
        return 'Local alert shown. Remote FCM warning: $warning';
      }
      return 'Local alert shown. No registered FCM token found yet.';
    } catch (e) {
      return 'Local alert shown (remote test failed: ${e.toString()})';
    }
  }

  Future<void> _rescheduleLocal(NotificationPreferences prefs) async {
    var split = _ref.read(workoutsNotifierProvider).activeSplit;
    if (split == null) {
      try {
        await _ref.read(workoutsNotifierProvider.notifier).loadWorkoutsData();
        if (!mounted) return;
        split = _ref.read(workoutsNotifierProvider).activeSplit;
      } catch (_) {}
    }
    final trainingWeekdays = <int>[];
    if (split != null) {
      for (final d in split.days) {
        if (!d.isRest && d.weekday != null && d.weekday! >= 1 && d.weekday! <= 7) {
          trainingWeekdays.add(d.weekday!);
        }
      }
    }
    if (trainingWeekdays.isEmpty) {
      trainingWeekdays.addAll(const [1, 2, 3, 4, 5, 6, 7]);
    }
    await NotificationEngine.instance.rescheduleFromSetup(
      prefs: prefs,
      trainingWeekdays: trainingWeekdays,
      splitName: split?.name,
    );
  }
}

final notificationsNotifierProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  final api = ref.watch(notificationApiServiceProvider);
  return NotificationsNotifier(api, ref);
});
