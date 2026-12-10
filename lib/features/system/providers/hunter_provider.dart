import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/hunter_models.dart';
import '../models/level_up_event.dart';
import '../services/hunter_service.dart';
import 'xp_feedback_provider.dart';

final hunterServiceProvider = Provider<HunterService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return HunterService(apiClient: apiClient);
});

class HunterState {
  final bool isLoading;
  final Quest? todayQuest;
  final HunterProfile? profile;
  final String? errorMessage;
  final String? lastRewardMessage;
  final LevelUpEvent? pendingLevelUp;

  const HunterState({
    required this.isLoading,
    this.todayQuest,
    this.profile,
    this.errorMessage,
    this.lastRewardMessage,
    this.pendingLevelUp,
  });

  const HunterState.initial()
      : isLoading = true,
        todayQuest = null,
        profile = null,
        errorMessage = null,
        lastRewardMessage = null,
        pendingLevelUp = null;

  HunterState copyWith({
    bool? isLoading,
    Quest? todayQuest,
    HunterProfile? profile,
    String? errorMessage,
    String? lastRewardMessage,
    LevelUpEvent? pendingLevelUp,
    bool clearPendingLevelUp = false,
  }) {
    return HunterState(
      isLoading: isLoading ?? this.isLoading,
      todayQuest: todayQuest ?? this.todayQuest,
      profile: profile ?? this.profile,
      errorMessage: errorMessage,
      lastRewardMessage: lastRewardMessage,
      pendingLevelUp: clearPendingLevelUp
          ? null
          : (pendingLevelUp ?? this.pendingLevelUp),
    );
  }
}

class HunterNotifier extends StateNotifier<HunterState> {
  final HunterService _service;
  final Ref _ref;

  HunterNotifier(this._service, this._ref) : super(const HunterState.initial()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final quest = await _service.getTodayQuest();
      final profile = await _service.getHunterProfile();
      state = state.copyWith(
        isLoading: false,
        todayQuest: quest,
        profile: profile,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<Quest?> refreshTodayQuest() async {
    try {
      final quest = await _service.getTodayQuest();
      state = state.copyWith(todayQuest: quest);
      return quest;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return null;
    }
  }

  Future<void> startQuest() async {
    final current = state.todayQuest;
    if (current == null) return;
    try {
      final updated = await _service.startQuest(current.id);
      state = state.copyWith(todayQuest: updated);
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  Future<void> updateProgress(String itemId, {int? count, int? delta}) async {
    final current = state.todayQuest;
    if (current == null) return;
    try {
      final updated = await _service.updateQuestProgress(
        current.id,
        itemId: itemId,
        count: count,
        delta: delta,
      );
      state = state.copyWith(todayQuest: updated);
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  void clearLevelUp() {
    if (state.pendingLevelUp != null) {
      state = state.copyWith(clearPendingLevelUp: true);
    }
  }

  void notifyLevelUpFromExternal(LevelUpEvent event) {
    if (event.newLevel <= event.oldLevel) return;
    state = state.copyWith(pendingLevelUp: event);
    // Refresh profile in the background so EXP ledger and stats reflect the gain.
    _refreshProfileQuietly();
  }

  Future<void> _refreshProfileQuietly() async {
    try {
      final updatedProfile = await _service.getHunterProfile();
      if (!mounted) return;
      state = state.copyWith(profile: updatedProfile);
    } catch (_) {}
  }

  Future<void> refreshProfile() => _refreshProfileQuietly();

  Future<bool> completeQuest() async {
    final current = state.todayQuest;
    if (current == null) return false;

    final beforeProfile = state.profile;
    try {
      final res = await _service.completeQuest(current.id);
      final questData = res['quest'] as Map<String, dynamic>;
      final updatedQuest = Quest.fromJson(questData);
      final xpEarned = (res['xp_earned'] as int?) ??
          (res['xp_gained'] as int?) ??
          0;
      final unlockedTitles =
          (res['unlocked_titles'] as List<dynamic>?)?.cast<String>() ?? [];

      String rewardMsg = 'Quest Cleared! +$xpEarned XP, Stats Upgraded!';
      if (unlockedTitles.isNotEmpty) {
        rewardMsg += ' Unlocked Title: ${unlockedTitles.join(", ")}';
      }

      final updatedProfile = await _service.getHunterProfile();
      final levelUpEvent = _detectLevelUp(
        response: res,
        beforeProfile: beforeProfile,
        afterProfile: updatedProfile,
        xpEarnedFromResponse: xpEarned,
        unlockedTitles: unlockedTitles,
      );

      state = state.copyWith(
        todayQuest: updatedQuest,
        profile: updatedProfile,
        lastRewardMessage: rewardMsg,
        pendingLevelUp: levelUpEvent,
      );
      // Immediately update auth user XP snapshot + trigger XP burst
      _ref.read(authNotifierProvider.notifier).applyXpSnapshot(
            xp: updatedProfile.xp,
            level: updatedProfile.level,
            xpIntoLevel: updatedProfile.xpIntoLevel,
            xpForNextLevel: updatedProfile.xpForNextLevel,
          );
      if (xpEarned > 0) {
        _ref.read(systemFeedbackProvider.notifier).recordXpGain(
              xpGained: xpEarned,
              newXp: updatedProfile.xp,
              newLevel: updatedProfile.level,
              xpIntoLevel: updatedProfile.xpIntoLevel,
              xpForNextLevel: updatedProfile.xpForNextLevel,
              oldLevel: beforeProfile?.level ?? updatedProfile.level,
              source: 'quest',
              label: updatedQuest.title,
            );
      }
      // Refresh auth profile user
      _ref.read(authNotifierProvider.notifier).checkAuthStatus();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  LevelUpEvent? _detectLevelUp({
    required Map<String, dynamic> response,
    required HunterProfile? beforeProfile,
    required HunterProfile afterProfile,
    required int xpEarnedFromResponse,
    required List<String> unlockedTitles,
  }) {
    final oldLevel = (response['old_level'] as int?) ?? beforeProfile?.level;
    final newLevel = (response['new_level'] as int?) ??
        (response['level'] as int?) ??
        afterProfile.level;

    if (oldLevel == null || newLevel <= oldLevel) {
      return null;
    }

    final oldRank = (response['old_rank'] as String?) ??
        beforeProfile?.rank ??
        afterProfile.rank;
    final newRank = (response['new_rank'] as String?) ?? afterProfile.rank;

    final xpGained = xpEarnedFromResponse > 0
        ? xpEarnedFromResponse
        : (beforeProfile != null
            ? (afterProfile.xp - beforeProfile.xp).clamp(0, 999999)
            : 0);

    Map<String, int>? statGains;
    final rawStatGains = response['stat_gains'];
    if (rawStatGains is Map<String, dynamic>) {
      statGains = {
        for (final entry in rawStatGains.entries)
          if (entry.value is int && (entry.value as int) > 0)
            entry.key.toUpperCase(): entry.value as int,
      };
    } else if (beforeProfile != null) {
      final diffs = <String, int>{
        'STR': afterProfile.stats.str - beforeProfile.stats.str,
        'AGI': afterProfile.stats.agi - beforeProfile.stats.agi,
        'VIT': afterProfile.stats.vit - beforeProfile.stats.vit,
        'END': afterProfile.stats.end - beforeProfile.stats.end,
      };
      diffs.removeWhere((_, v) => v <= 0);
      if (diffs.isNotEmpty) {
        statGains = diffs;
      }
    }

    final unlockedTitle = unlockedTitles.isNotEmpty
        ? unlockedTitles.first
        : response['unlocked_title'] as String?;

    return LevelUpEvent(
      oldLevel: oldLevel,
      newLevel: newLevel,
      oldRank: oldRank,
      newRank: newRank,
      xpGained: xpGained,
      statGains: statGains,
      unlockedTitle: unlockedTitle,
    );
  }
}

final hunterNotifierProvider =
    StateNotifierProvider<HunterNotifier, HunterState>((ref) {
  final service = ref.watch(hunterServiceProvider);
  return HunterNotifier(service, ref);
});
