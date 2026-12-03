import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../network/api_client.dart';
import '../storage/secure_storage_service.dart';

class FeatureFlags {
  final bool competition;
  final bool aiCounter;

  const FeatureFlags({
    this.competition = false,
    this.aiCounter = false,
  });

  static const allOff = FeatureFlags(competition: false, aiCounter: false);

  factory FeatureFlags.fromJson(Map<String, dynamic> json) {
    final comp = json['competition'] as bool? ?? false;
    final ai = json['ai_counter'] as bool? ?? comp;
    return FeatureFlags(
      competition: comp,
      aiCounter: ai,
    );
  }

  Map<String, dynamic> toJson() => {
        'competition': competition,
        'ai_counter': aiCounter,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeatureFlags &&
          runtimeType == other.runtimeType &&
          competition == other.competition &&
          aiCounter == other.aiCounter;

  @override
  int get hashCode => competition.hashCode ^ aiCounter.hashCode;
}

class FeatureFlagsNotifier extends StateNotifier<FeatureFlags> {
  final ApiClient _apiClient;
  final SecureStorageService _storage;

  static const bool _hasCompileTimeCompetition =
      bool.hasEnvironment('FEATURE_COMPETITION');
  static const bool _compileTimeCompetition =
      bool.fromEnvironment('FEATURE_COMPETITION', defaultValue: false);

  FeatureFlagsNotifier({
    required ApiClient apiClient,
    required SecureStorageService storage,
    bool autoLoad = true,
  })  : _apiClient = apiClient,
        _storage = storage,
        super(_initialFlags()) {
    if (autoLoad) {
      load();
    }
  }

  static FeatureFlags _initialFlags() {
    if (_hasCompileTimeCompetition) {
      return FeatureFlags(
        competition: _compileTimeCompetition,
        aiCounter: _compileTimeCompetition,
      );
    }
    return FeatureFlags.allOff;
  }

  Future<void> load() async {
    if (_hasCompileTimeCompetition) {
      state = FeatureFlags(
        competition: _compileTimeCompetition,
        aiCounter: _compileTimeCompetition,
      );
      return;
    }

    // 1. Load cached flags if available so offline start is fast & consistent
    try {
      final cached = await _storage.getFeatureFlagsJson();
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached) as Map<String, dynamic>;
        state = FeatureFlags.fromJson(decoded);
      }
    } catch (_) {
      // Ignore cache read/decode errors; keep allOff default
    }

    // 2. Refresh from server (/api/config/features)
    try {
      final response = await _apiClient.dio.get('/api/config/features');
      if (response.data is Map<String, dynamic>) {
        final fetched = FeatureFlags.fromJson(response.data as Map<String, dynamic>);
        state = fetched;
        try {
          await _storage.saveFeatureFlagsJson(jsonEncode(fetched.toJson()));
        } catch (_) {
          // Ignore cache write errors
        }
      }
    } catch (_) {
      // If fetch fails and nothing was cached, state remains FeatureFlags.allOff
    }
  }
}

final featureFlagsProvider =
    StateNotifierProvider<FeatureFlagsNotifier, FeatureFlags>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final storage = ref.watch(secureStorageProvider);
  return FeatureFlagsNotifier(apiClient: apiClient, storage: storage);
});
