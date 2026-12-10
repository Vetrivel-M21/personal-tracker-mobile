import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../habits/models/daily_progress.dart';

class ProgressService {
  final ApiClient apiClient;

  ProgressService({required this.apiClient});

  Future<DailyProgress?> getProgress(String date) async {
    try {
      final response = await apiClient.dio.get('/api/progress/$date');
      final data = response.data;
      if (data is! Map<String, dynamic>) return null;
      final entryJson = (data['entry'] as Map<String, dynamic>?) ?? data;
      return DailyProgress.fromJson(entryJson);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      final message = e.response?.data?['error'] ?? 'Failed to load progress';
      throw Exception(message);
    }
  }

  Future<DailyProgress> upsertProgress({
    required String date,
    required List<String> completedHabitIds,
    Map<String, int>? habitLogs,
    required double learningHours,
    required String mood,
    int? energy,
    int? sleepQuality,
    double? weightKg,
    required String notes,
  }) async {
    try {
      final response = await apiClient.dio.put(
        '/api/progress/$date',
        data: {
          'completed_habit_ids': completedHabitIds,
          if (habitLogs != null) 'habit_logs': habitLogs,
          'learning_hours': learningHours,
          'mood': mood,
          if (energy != null) 'energy': energy,
          if (sleepQuality != null) 'sleep_quality': sleepQuality,
          if (weightKg != null) 'weight_kg': weightKg,
          'notes': notes,
        },
      );
      final data = response.data as Map<String, dynamic>;
      final entryJson = (data['entry'] as Map<String, dynamic>?) ?? data;
      return DailyProgress.fromJson(entryJson);
    } on DioException catch (e) {
      final message = e.response?.data?['error'] ?? 'Failed to save progress';
      throw Exception(message);
    }
  }
}
