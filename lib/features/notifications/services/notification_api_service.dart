import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../models/notification_preferences.dart';

class NotificationApiService {
  final ApiClient apiClient;

  NotificationApiService({required this.apiClient});

  Future<void> registerDeviceToken({
    required String fcmToken,
    String platform = 'android',
    String? deviceLabel,
    String? appVersion,
  }) async {
    try {
      await apiClient.dio.put(
        '/api/me/notifications/token',
        data: {
          'fcm_token': fcmToken,
          'platform': platform,
          if (deviceLabel != null) 'device_label': deviceLabel,
          if (appVersion != null) 'app_version': appVersion,
        },
      );
    } on DioException catch (e) {
      final msg =
          e.response?.data?['error'] ?? 'Failed to register notification token';
      throw Exception(msg);
    }
  }

  Future<void> deleteDeviceToken(String fcmToken) async {
    try {
      await apiClient.dio.delete(
        '/api/me/notifications/token',
        queryParameters: {'fcm_token': fcmToken},
      );
    } catch (_) {}
  }

  Future<NotificationPreferences> getPreferences() async {
    try {
      final response =
          await apiClient.dio.get('/api/me/notifications/preferences');
      return NotificationPreferences.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      final msg =
          e.response?.data?['error'] ?? 'Failed to load notification settings';
      throw Exception(msg);
    }
  }

  Future<NotificationPreferences> updatePreferences(
    NotificationPreferences prefs,
  ) async {
    try {
      final response = await apiClient.dio.put(
        '/api/me/notifications/preferences',
        data: prefs.toJson(),
      );
      return NotificationPreferences.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      final msg =
          e.response?.data?['error'] ?? 'Failed to save notification settings';
      throw Exception(msg);
    }
  }

  Future<Map<String, dynamic>> sendTestPush() async {
    try {
      final response = await apiClient.dio.post('/api/me/notifications/test');
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      final msg =
          e.response?.data?['error'] ?? 'Failed to send test notification';
      throw Exception(msg);
    }
  }

  Future<void> syncTimezone(String ianaTimezone) async {
    try {
      await apiClient.dio.put(
        '/api/me/profile',
        data: {'timezone': ianaTimezone},
      );
    } catch (_) {}
  }
}
