import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../auth/providers/auth_provider.dart';

class OnboardingDraft {
  final int step;
  final String displayName;
  final String username;
  final int? heightCm;
  final double? weightKg;
  final String units;
  final String? dateOfBirth;
  final String primaryGoal;
  final String experience;
  final List<int> trainingWeekdays;
  final int sessionMinutes;
  final String equipment;
  final bool consentRecorded;
  final List<String> limitations;
  final List<String> healthFlags;
  final bool clearanceAck;

  const OnboardingDraft({
    this.step = 0,
    this.displayName = '',
    this.username = '',
    this.heightCm,
    this.weightKg,
    this.units = 'metric',
    this.dateOfBirth,
    this.primaryGoal = 'general',
    this.experience = 'none',
    this.trainingWeekdays = const [1, 3, 5],
    this.sessionMinutes = 30,
    this.equipment = 'none',
    this.consentRecorded = false,
    this.limitations = const [],
    this.healthFlags = const [],
    this.clearanceAck = false,
  });

  bool get hasRedFlags => healthFlags.any((f) =>
      f == 'heart_bp' ||
      f == 'chest_pain_dizziness' ||
      f == 'recent_surgery_injury' ||
      f == 'pregnancy_postpartum');

  OnboardingDraft copyWith({
    int? step,
    String? displayName,
    String? username,
    int? heightCm,
    double? weightKg,
    String? units,
    String? dateOfBirth,
    String? primaryGoal,
    String? experience,
    List<int>? trainingWeekdays,
    int? sessionMinutes,
    String? equipment,
    bool? consentRecorded,
    List<String>? limitations,
    List<String>? healthFlags,
    bool? clearanceAck,
  }) {
    return OnboardingDraft(
      step: step ?? this.step,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      units: units ?? this.units,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      primaryGoal: primaryGoal ?? this.primaryGoal,
      experience: experience ?? this.experience,
      trainingWeekdays: trainingWeekdays ?? this.trainingWeekdays,
      sessionMinutes: sessionMinutes ?? this.sessionMinutes,
      equipment: equipment ?? this.equipment,
      consentRecorded: consentRecorded ?? this.consentRecorded,
      limitations: limitations ?? this.limitations,
      healthFlags: healthFlags ?? this.healthFlags,
      clearanceAck: clearanceAck ?? this.clearanceAck,
    );
  }

  Map<String, dynamic> toJson() => {
        'step': step,
        'display_name': displayName,
        'username': username,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'units': units,
        'date_of_birth': dateOfBirth,
        'primary_goal': primaryGoal,
        'experience': experience,
        'training_weekdays': trainingWeekdays,
        'session_minutes': sessionMinutes,
        'equipment': equipment,
        'consent_recorded': consentRecorded,
        'limitations': limitations,
        'health_flags': healthFlags,
        'clearance_ack': clearanceAck,
      };

  factory OnboardingDraft.fromJson(Map<String, dynamic> json) {
    return OnboardingDraft(
      step: json['step'] as int? ?? 0,
      displayName: json['display_name'] as String? ?? '',
      username: json['username'] as String? ?? '',
      heightCm: json['height_cm'] as int?,
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      units: json['units'] as String? ?? 'metric',
      dateOfBirth: json['date_of_birth'] as String?,
      primaryGoal: json['primary_goal'] as String? ?? 'general',
      experience: json['experience'] as String? ?? 'none',
      trainingWeekdays:
          (json['training_weekdays'] as List?)?.cast<int>() ?? const [1, 3, 5],
      sessionMinutes: json['session_minutes'] as int? ?? 30,
      equipment: json['equipment'] as String? ?? 'none',
      consentRecorded: json['consent_recorded'] as bool? ?? false,
      limitations:
          (json['limitations'] as List?)?.cast<String>() ?? const [],
      healthFlags:
          (json['health_flags'] as List?)?.cast<String>() ?? const [],
      clearanceAck: json['clearance_ack'] as bool? ?? false,
    );
  }
}

class GeneratedPlanDayModel {
  final int weekday;
  final String name;
  final bool isRest;
  final List<String> exerciseNames;

  const GeneratedPlanDayModel({
    required this.weekday,
    required this.name,
    required this.isRest,
    required this.exerciseNames,
  });

  factory GeneratedPlanDayModel.fromJson(Map<String, dynamic> json) {
    final exList = (json['exercises'] as List? ?? [])
        .map((e) => (e as Map<String, dynamic>)['exercise_name'] as String? ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    return GeneratedPlanDayModel(
      weekday: json['weekday'] as int? ?? 1,
      name: json['name'] as String? ?? '',
      isRest: json['is_rest'] as bool? ?? false,
      exerciseNames: exList,
    );
  }
}

class GeneratedPlanModel {
  final String name;
  final String splitType;
  final bool isStarterPlan;
  final String cautionMessage;
  final String disclaimer;
  final List<GeneratedPlanDayModel> days;

  const GeneratedPlanModel({
    required this.name,
    required this.splitType,
    required this.isStarterPlan,
    required this.cautionMessage,
    required this.disclaimer,
    required this.days,
  });

  factory GeneratedPlanModel.fromJson(Map<String, dynamic> json) {
    return GeneratedPlanModel(
      name: json['name'] as String? ?? 'Awakening Plan',
      splitType: json['split_type'] as String? ?? 'full_body',
      isStarterPlan: json['is_starter_plan'] as bool? ?? false,
      cautionMessage: json['caution_message'] as String? ?? '',
      disclaimer: json['disclaimer'] as String? ??
          'Not medical advice. Consult a healthcare professional before starting an exercise program.',
      days: (json['days'] as List? ?? [])
          .map((d) => GeneratedPlanDayModel.fromJson(d as Map<String, dynamic>))
          .toList(),
    );
  }
}

class OnboardingService {
  final ApiClient apiClient;
  final SecureStorageService storage;

  OnboardingService({required this.apiClient, required this.storage});

  Future<OnboardingDraft?> loadDraft() async {
    try {
      final raw = await storage.getOnboardingDraftJson();
      if (raw == null || raw.isEmpty) return null;
      return OnboardingDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveDraft(OnboardingDraft draft) async {
    try {
      await storage.saveOnboardingDraftJson(jsonEncode(draft.toJson()));
    } catch (_) {}
  }

  Future<void> clearDraft() async {
    try {
      await storage.clearOnboardingDraft();
    } catch (_) {}
  }

  Future<void> recordConsent({String version = 'v1.0'}) async {
    await apiClient.dio.post(
      '/api/me/consent',
      data: {'consent_version': version},
    );
  }

  Future<void> saveProfile(
    OnboardingDraft draft, {
    required String timezone,
    bool onboardingCompleted = true,
  }) async {
    final payload = <String, dynamic>{
      'primary_goal': draft.primaryGoal,
      'experience': draft.experience,
      'training_weekdays': draft.trainingWeekdays,
      'session_minutes': draft.sessionMinutes,
      'equipment': draft.equipment,
      'limitations': draft.limitations,
      'health_flags': draft.healthFlags,
      'clearance_ack': draft.clearanceAck,
      'units': draft.units,
      'timezone': timezone,
      'onboarding_completed': onboardingCompleted,
    };
    if (draft.heightCm != null) payload['height_cm'] = draft.heightCm;
    if (draft.weightKg != null) payload['weight_kg'] = draft.weightKg;
    if (draft.dateOfBirth != null && draft.dateOfBirth!.isNotEmpty) {
      payload['date_of_birth'] = draft.dateOfBirth;
    }
    await apiClient.dio.put('/api/me/profile', data: payload);
  }

  Future<GeneratedPlanModel> generatePlanPreview() async {
    final res = await apiClient.dio.post('/api/plans/generate');
    return GeneratedPlanModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<GeneratedPlanModel> acceptPlan() async {
    final res = await apiClient.dio.post('/api/plans/accept');
    final data = res.data as Map<String, dynamic>;
    return GeneratedPlanModel.fromJson(data['plan'] as Map<String, dynamic>);
  }

  Future<GeneratedPlanModel> regeneratePlan() async {
    try {
      final res = await apiClient.dio.post('/api/plans/regenerate');
      final data = res.data as Map<String, dynamic>;
      return GeneratedPlanModel.fromJson(data['plan'] as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 429 && e.response?.data is Map) {
        final msg = (e.response!.data as Map)['error'] as String? ??
            'Plan can only be regenerated once every 24 hours.';
        throw Exception(msg);
      }
      rethrow;
    }
  }
}

final onboardingServiceProvider = Provider<OnboardingService>((ref) {
  return OnboardingService(
    apiClient: ref.watch(apiClientProvider),
    storage: ref.watch(secureStorageProvider),
  );
});
