import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';

class FocusSessionSummary {
  final String id;
  final String sessionType;
  final int durationMinutes;
  final String completedAt;

  const FocusSessionSummary({
    required this.id,
    required this.sessionType,
    required this.durationMinutes,
    required this.completedAt,
  });

  factory FocusSessionSummary.fromJson(Map<String, dynamic> json) {
    return FocusSessionSummary(
      id: json['id'] as String? ?? '',
      sessionType: json['session_type'] as String? ?? 'Focus',
      durationMinutes: json['duration_minutes'] as int? ?? 25,
      completedAt: json['completed_at'] as String? ?? '',
    );
  }
}

class FocusLogResult {
  final FocusSessionSummary session;
  final int totalMinutesThisWeek;
  final int xpGained;
  final int? xp;
  final int? level;
  final int? xpIntoLevel;
  final int? xpForNextLevel;
  final int? oldLevel;
  final int? newLevel;
  final String? oldRank;
  final String? newRank;

  const FocusLogResult({
    required this.session,
    required this.totalMinutesThisWeek,
    required this.xpGained,
    this.xp,
    this.level,
    this.xpIntoLevel,
    this.xpForNextLevel,
    this.oldLevel,
    this.newLevel,
    this.oldRank,
    this.newRank,
  });

  factory FocusLogResult.fromJson(Map<String, dynamic> data) {
    final sessionData = data['session'] as Map<String, dynamic>? ?? data;
    return FocusLogResult(
      session: FocusSessionSummary.fromJson(sessionData),
      totalMinutesThisWeek: data['total_minutes_this_week'] as int? ?? 0,
      xpGained: data['xp_gained'] as int? ?? 0,
      xp: data['xp'] as int?,
      level: data['level'] as int?,
      xpIntoLevel: data['xp_into_level'] as int?,
      xpForNextLevel: data['xp_for_next_level'] as int?,
      oldLevel: data['old_level'] as int?,
      newLevel: data['new_level'] as int?,
      oldRank: data['old_rank'] as String?,
      newRank: data['new_rank'] as String?,
    );
  }
}

class FocusService {
  final ApiClient apiClient;

  FocusService({required this.apiClient});

  Future<FocusLogResult> logFocusSession({
    required String sessionType,
    required int durationMinutes,
  }) async {
    try {
      final response = await apiClient.dio.post(
        '/api/focus-sessions',
        data: {
          'session_type': sessionType,
          'duration_minutes': durationMinutes,
        },
      );
      final data = response.data as Map<String, dynamic>;
      return FocusLogResult.fromJson(data);
    } on DioException catch (e) {
      final message =
          e.response?.data?['error'] ?? 'Failed to log focus session';
      throw Exception(message);
    }
  }

  Future<List<FocusSessionSummary>> listFocusSessions() async {
    try {
      final response = await apiClient.dio.get('/api/focus-sessions');
      final raw = response.data;
      final List<dynamic> list;
      if (raw is Map<String, dynamic>) {
        list = raw['entries'] as List<dynamic>? ?? const [];
      } else if (raw is List<dynamic>) {
        list = raw;
      } else {
        list = const [];
      }
      return list
          .map((e) => FocusSessionSummary.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      final message =
          e.response?.data?['error'] ?? 'Failed to load focus history';
      throw Exception(message);
    }
  }
}
