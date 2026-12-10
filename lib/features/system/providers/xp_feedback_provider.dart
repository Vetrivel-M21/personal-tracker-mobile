import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../path/models/ascension_models.dart';
import '../models/level_up_event.dart';
import 'hunter_provider.dart';

class XpBurstEvent {
  final int sequence;
  final int amount;
  final String source;
  final String label;
  final String? statType;

  const XpBurstEvent({
    required this.sequence,
    required this.amount,
    required this.source,
    required this.label,
    this.statType,
  });
}

class StreakMilestoneEvent {
  final int sequence;
  final int streak;
  final bool shieldGranted;

  const StreakMilestoneEvent({
    required this.sequence,
    required this.streak,
    required this.shieldGranted,
  });
}

class SystemBannerEvent {
  final int sequence;
  final String tag;
  final String title;
  final String subtitle;
  final bool isGold;

  const SystemBannerEvent({
    required this.sequence,
    required this.tag,
    required this.title,
    required this.subtitle,
    this.isGold = false,
  });
}

class SystemFeedbackState {
  final XpBurstEvent? latestXpBurst;
  final StreakMilestoneEvent? latestStreakMilestone;
  final SystemBannerEvent? latestBanner;

  const SystemFeedbackState({
    this.latestXpBurst,
    this.latestStreakMilestone,
    this.latestBanner,
  });

  SystemFeedbackState copyWith({
    XpBurstEvent? latestXpBurst,
    bool clearXpBurst = false,
    StreakMilestoneEvent? latestStreakMilestone,
    bool clearStreakMilestone = false,
    SystemBannerEvent? latestBanner,
    bool clearBanner = false,
  }) {
    return SystemFeedbackState(
      latestXpBurst:
          clearXpBurst ? null : (latestXpBurst ?? this.latestXpBurst),
      latestStreakMilestone: clearStreakMilestone
          ? null
          : (latestStreakMilestone ?? this.latestStreakMilestone),
      latestBanner: clearBanner ? null : (latestBanner ?? this.latestBanner),
    );
  }
}

class SystemFeedbackNotifier extends StateNotifier<SystemFeedbackState> {
  final Ref _ref;
  int _seq = 0;

  SystemFeedbackNotifier(this._ref) : super(const SystemFeedbackState());

  void recordXpGain({
    required int xpGained,
    required int newXp,
    int? newLevel,
    int? xpIntoLevel,
    int? xpForNextLevel,
    int? oldLevel,
    String? oldRank,
    String? newRank,
    String source = 'system',
    String label = 'EXP GAINED',
    String? statType,
    Map<String, int>? statGains,
  }) {
    final prevUserXp = _ref.read(authNotifierProvider).user?.xp ?? 0;
    final resolvedOldLevel = oldLevel ?? levelFromXP(prevUserXp);
    final resolvedNewLevel = newLevel ?? levelFromXP(newXp);
    final resolvedOldRank = oldRank ?? tierForLevel(resolvedOldLevel).rank;
    final resolvedNewRank = newRank ?? tierForLevel(resolvedNewLevel).rank;
    final levelStart = totalXPForLevel(resolvedNewLevel);
    final nextLevelXp = totalXPForLevel((resolvedNewLevel + 1).clamp(1, 99));
    final resolvedInto = xpIntoLevel ?? (newXp - levelStart).clamp(0, nextLevelXp);
    final resolvedNext = xpForNextLevel ?? nextLevelXp;

    _ref.read(authNotifierProvider.notifier).applyXpSnapshot(
          xp: newXp,
          level: resolvedNewLevel,
          xpIntoLevel: resolvedInto,
          xpForNextLevel: resolvedNext,
        );

    if (xpGained > 0) {
      _seq++;
      state = state.copyWith(
        latestXpBurst: XpBurstEvent(
          sequence: _seq,
          amount: xpGained,
          source: source,
          label: label,
          statType: statType,
        ),
      );
    }

    if (resolvedNewLevel > resolvedOldLevel) {
      _ref.read(hunterNotifierProvider.notifier).notifyLevelUpFromExternal(
            LevelUpEvent(
              oldLevel: resolvedOldLevel,
              newLevel: resolvedNewLevel,
              oldRank: resolvedOldRank,
              newRank: resolvedNewRank,
              xpGained: xpGained > 0 ? xpGained : 0,
              statGains: statGains,
            ),
          );
    } else if (xpGained > 0) {
      _ref.read(hunterNotifierProvider.notifier).refreshProfile();
    }
  }

  void checkStreakMilestone({
    required int previousStreak,
    required int currentStreak,
    required int previousShields,
    required int currentShields,
  }) {
    const milestones = {3, 7, 14, 21, 30, 50, 75, 100};
    final shieldGranted = currentShields > previousShields;
    final hitMilestone = currentStreak > previousStreak &&
        (milestones.contains(currentStreak) ||
            (currentStreak >= 7 && currentStreak % 7 == 0));

    if (hitMilestone || shieldGranted) {
      _seq++;
      state = state.copyWith(
        latestStreakMilestone: StreakMilestoneEvent(
          sequence: _seq,
          streak: currentStreak,
          shieldGranted: shieldGranted,
        ),
        latestBanner: SystemBannerEvent(
          sequence: _seq,
          tag: shieldGranted ? 'SHIELD GRANTED' : 'STREAK MILESTONE',
          title: '$currentStreak-Day System Streak!',
          subtitle: shieldGranted
              ? 'Consistency rewarded: +1 Streak Shield banked.'
              : 'Your daily discipline chain grows stronger.',
          isGold: true,
        ),
      );
    }
  }

  void notifyAllHabitsCleared(int count) {
    if (count <= 0) return;
    _seq++;
    state = state.copyWith(
      latestBanner: SystemBannerEvent(
        sequence: _seq,
        tag: 'DAILY PROTOCOLS CLEARED',
        title: 'All $count Habits Complete',
        subtitle: 'Daily discipline synchronized. Consistency stat reinforced.',
        isGold: false,
      ),
    );
  }

  void notifyBanner({
    required String tag,
    required String title,
    required String subtitle,
    bool isGold = false,
  }) {
    _seq++;
    state = state.copyWith(
      latestBanner: SystemBannerEvent(
        sequence: _seq,
        tag: tag,
        title: title,
        subtitle: subtitle,
        isGold: isGold,
      ),
    );
  }

  void clearXpBurst() => state = state.copyWith(clearXpBurst: true);
  void clearBanner() => state = state.copyWith(clearBanner: true);
  void clearStreakMilestone() =>
      state = state.copyWith(clearStreakMilestone: true);
}

final systemFeedbackProvider =
    StateNotifierProvider<SystemFeedbackNotifier, SystemFeedbackState>((ref) {
  return SystemFeedbackNotifier(ref);
});
