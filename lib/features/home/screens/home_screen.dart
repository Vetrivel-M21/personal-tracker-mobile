import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/user_model.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/exp_bar.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/level_badge.dart';
import '../../../widgets/milestone_preview_card.dart';
import '../../../widgets/rank_badge.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../../widgets/xp_progress_ring.dart';
import '../../auth/providers/auth_provider.dart';
import '../../habits/providers/habits_provider.dart';
import '../../habits/screens/habits_screen.dart';
import '../../path/models/ascension_models.dart';
import '../../path/screens/ascension_path_screen.dart';
import '../../path/widgets/tier_crest_painter.dart';
import '../../sharing/screens/invite_stats_screen.dart';
import '../../system/providers/hunter_provider.dart';
import '../../system/screens/hunter_profile_screen.dart';
import '../../system/screens/hunter_quest_screen.dart';
import '../../system/widgets/hunter_quest_card.dart';
import '../../workouts/providers/workouts_provider.dart';
import '../../activity/widgets/step_summary_card.dart';
import '../widgets/daily_status_summary_card.dart';
import '../widgets/discipline_bento_section.dart';
import '../widgets/next_workout_window.dart';
import '../widgets/quick_habits_window.dart';
import '../widgets/system_stats_window.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static String _formattedDate(DateTime date) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }

  static String _firstName(UserModel? user) {
    final raw = user?.displayName.trim() ?? '';
    if (raw.isEmpty) return 'Hunter';
    final parts = raw.split(RegExp(r'\s+'));
    return parts.first.isNotEmpty ? parts.first : raw;
  }

  static List<int> _upcomingMilestoneLevels(int currentLevel) {
    if (currentLevel >= 99) return const [99];
    final targets = <int>{};
    targets.add((currentLevel + 1).clamp(1, 99));
    for (final tier in kAscensionTiers) {
      if (tier.from > currentLevel && targets.length < 4) {
        targets.add(tier.from);
      }
    }
    if (99 > currentLevel && targets.length < 4) {
      targets.add(99);
    }
    var nextStep = currentLevel + 2;
    while (targets.length < 4 && nextStep <= 99) {
      targets.add(nextStep);
      nextStep++;
    }
    final sorted = targets.toList()..sort();
    return sorted;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authStatus = ref.watch(authNotifierProvider.select((s) => s.status));
    final authError =
        ref.watch(authNotifierProvider.select((s) => s.errorMessage));
    final user = ref.watch(authNotifierProvider.select((s) => s.user));

    if (authStatus == AuthStatus.error && user == null) {
      return Scaffold(
        backgroundColor: AppColors.bgMain,
        body: SafeArea(
          child: EmptyState(
            icon: AppIcons.errorOutline,
            title: 'System Connection Lost',
            description:
                authError ?? 'Please check your connection and retry.',
            buttonText: 'Retry',
            onButtonPressed: () =>
                ref.read(authNotifierProvider.notifier).checkAuthStatus(),
          ),
        ),
      );
    }

    final isInitialLoad = authStatus == AuthStatus.loading && user == null;

    Future<void> refreshAll() async {
      await Future.wait([
        ref.read(hunterNotifierProvider.notifier).load(),
        ref.read(habitsNotifierProvider.notifier).loadTodayData(),
        ref.read(workoutsNotifierProvider.notifier).loadWorkoutsData(),
        ref.read(authNotifierProvider.notifier).checkAuthStatus(),
      ]);
    }

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface2,
          onRefresh: refreshAll,
          child: isInitialLoad
              ? const _HomeSkeletonBody()
              : _HomeSystemDashboardBody(user: user),
        ),
      ),
    );
  }
}

class _HomeSystemDashboardBody extends ConsumerWidget {
  final UserModel? user;

  const _HomeSystemDashboardBody({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTitle = ref.watch(
      hunterNotifierProvider.select((s) => s.profile?.activeTitle),
    );
    final quest =
        ref.watch(hunterNotifierProvider.select((s) => s.todayQuest));
    final streak = ref.watch(
      habitsNotifierProvider.select((s) => s.streakStats.currentStreak),
    );
    final shields = ref.watch(
      habitsNotifierProvider.select((s) => s.streakStats.shieldsRemaining),
    );
    final habitsLoading = ref.watch(
      habitsNotifierProvider.select(
        (s) =>
            s.isLoading && s.habits.isEmpty && s.weekProgressByDate.isEmpty,
      ),
    );
    final habitsError =
        ref.watch(habitsNotifierProvider.select((s) => s.errorMessage));
    final todayQuestCompleted = quest?.isCompleted ?? false;
    final weekEntries = ref.watch(
      habitsNotifierProvider.select(
        (s) => s.buildCurrentWeekEntries(
          todayQuestCompleted: todayQuestCompleted,
        ),
      ),
    );

    final now = DateTime.now();
    final firstName = HomeScreen._firstName(user);
    final dateLine = HomeScreen._formattedDate(now);
    final xp = user?.xp ?? 0;
    final level = levelFromXP(xp);
    final tier = tierForLevel(level);
    final tierIdx = kAscensionTiers.indexOf(tier);
    final nextTier =
        tierIdx >= 0 && tierIdx < kAscensionTiers.length - 1
            ? kAscensionTiers[tierIdx + 1]
            : null;
    final isMaxLevel = level >= 99;
    final levelStartXp = totalXPForLevel(level);
    final nextLevelXp = totalXPForLevel((level + 1).clamp(1, 99));
    final levelSpan = (nextLevelXp - levelStartXp).clamp(1, 999999);
    final xpInto =
        isMaxLevel ? levelSpan : (xp - levelStartXp).clamp(0, levelSpan);
    final xpToNext = isMaxLevel ? 0 : (nextLevelXp - xp).clamp(0, nextLevelXp);
    final levelProgress =
        isMaxLevel ? 1.0 : (xpInto / levelSpan).clamp(0.0, 1.0);
    final isNearLevelUp = !isMaxLevel && levelProgress >= 0.80;
    final hasPendingTrialAlert = quest != null && !quest.isCompleted;
    final canClaimTrial =
        quest != null && quest.allItemsFinished && !quest.isCompleted;
    final isMilestoneStreak = streak >= 7;
    final milestones = HomeScreen._upcomingMilestoneLevels(level);

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(bottom: AppSpacing.bottomNavClearance),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // 1. System Online Header
              AppStaggeredEntrance(
                index: 0,
                child: _SystemOnlineHeader(
                  firstName: firstName,
                  dateLine: dateLine,
                  streak: streak,
                  isMilestoneStreak: isMilestoneStreak,
                  hasPendingTrialAlert: hasPendingTrialAlert,
                  canClaimTrial: canClaimTrial,
                  onTapStatus: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const HunterQuestScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2. Hero System Status Window (Rank + Level + XP Bar)
                    AppStaggeredEntrance(
                      index: 1,
                      child: _HunterStatusHeroCard(
                        displayName:
                            (user?.displayName.isNotEmpty ?? false)
                                ? user!.displayName
                                : 'Hunter',
                        activeTitle: activeTitle,
                        tier: tier,
                        nextTier: nextTier,
                        level: level,
                        currentXp: xp,
                        xpInto: xpInto,
                        levelSpan: levelSpan,
                        xpToNext: xpToNext,
                        levelProgress: levelProgress,
                        isMaxLevel: isMaxLevel,
                        isNearLevelUp: isNearLevelUp,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const HunterProfileScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 3. Daily Streak + Shields + Weekly Consistency
                    AppStaggeredEntrance(
                      index: 2,
                      child: DisciplineBentoSection(
                        isLoading: habitsLoading,
                        errorMessage: habitsError,
                        streak: streak,
                        shields: shields,
                        isMilestoneStreak: isMilestoneStreak,
                        weekEntries: weekEntries,
                        onRetry: () => ref
                            .read(habitsNotifierProvider.notifier)
                            .loadTodayData(),
                        onOpenHabits: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const HabitsScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 3b. Daily Steps & Active Time (above-the-fold visibility)
                    const AppStaggeredEntrance(
                      index: 3,
                      child: StepSummaryCard(),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 4. Today's Quests / Daily Missions
                    const AppStaggeredEntrance(
                      index: 3,
                      child: HunterQuestCard(),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 5. Quick Habits Checklist (1-tap Yes/No, Numeric, Timer)
                    const AppStaggeredEntrance(
                      index: 4,
                      child: QuickHabitsWindow(),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 6. Today's Progress / Condition Summary
                    const AppStaggeredEntrance(
                      index: 5,
                      child: DailyStatusSummaryCard(),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 7. Recommended / Next Workout
                    const AppStaggeredEntrance(
                      index: 6,
                      child: NextWorkoutWindow(),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 8. System Parameters / Stats Overview
                    const AppStaggeredEntrance(
                      index: 7,
                      child: SystemStatsWindow(),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 9. Ascension Path Milestones
                    AppStaggeredEntrance(
                      index: 8,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: 'NEXT ON THE PATH',
                            actionLabel: 'Full Path',
                            onActionTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const AscensionPathScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (int i = 0; i < milestones.length; i++) ...[
                                    MilestonePreviewCard(
                                      targetLevel: milestones[i],
                                      currentLevel: level,
                                      currentXp: xp,
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const AscensionPathScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                    if (i < milestones.length - 1)
                                      const SizedBox(width: AppSpacing.sm),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 10. Invite Allies & Friends (bottom of Home, non-intrusive)
                    AppStaggeredEntrance(
                      index: 9,
                      child: AppPressable(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const InviteStatsScreen(),
                            ),
                          );
                        },
                        child: HudPanel(
                          borderColor: AppColors.primary.withValues(alpha: 0.3),
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryMuted,
                                  borderRadius: AppSpacing.roundedSm,
                                ),
                                child: const Icon(
                                  AppIcons.share,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'INVITE ALLIES TO E-RANKER',
                                      style: AppTypography.hudTag.copyWith(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Share your referral card & compete with friends',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                AppIcons.chevronRight,
                                color: AppColors.textSecondary,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _SystemOnlineHeader extends StatelessWidget {
  final String firstName;
  final String dateLine;
  final int streak;
  final bool isMilestoneStreak;
  final bool hasPendingTrialAlert;
  final bool canClaimTrial;
  final VoidCallback onTapStatus;

  const _SystemOnlineHeader({
    required this.firstName,
    required this.dateLine,
    required this.streak,
    required this.isMilestoneStreak,
    required this.hasPendingTrialAlert,
    required this.canClaimTrial,
    required this.onTapStatus,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor =
        canClaimTrial ? AppColors.rankViolet : AppColors.primary;
    final statusText = canClaimTrial ? 'REWARD READY' : 'SYSTEM ONLINE';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                        boxShadow: [AppColors.earnedGlow(statusColor)],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      statusText,
                      style: AppTypography.hudTag.copyWith(
                        color: statusColor,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Welcome back, $firstName',
                  style: AppTypography.headingLarge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  dateLine,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _HeaderStatusChip(
            streak: streak,
            isMilestoneStreak: isMilestoneStreak,
            hasAlertDot: hasPendingTrialAlert,
            onTap: onTapStatus,
          ),
        ],
      ),
    );
  }
}

class _HeaderStatusChip extends StatelessWidget {
  final int streak;
  final bool isMilestoneStreak;
  final bool hasAlertDot;
  final VoidCallback onTap;

  const _HeaderStatusChip({
    required this.streak,
    required this.isMilestoneStreak,
    required this.hasAlertDot,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color flameColor = isMilestoneStreak
        ? AppColors.gold
        : streak > 0
            ? AppColors.orange
            : AppColors.textMuted;

    return AppPressable(
      onTap: onTap,
      child: Material(
        color: AppColors.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.roundedFull,
          side: BorderSide(
            color: isMilestoneStreak
                ? AppColors.gold.withValues(alpha: 0.5)
                : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.roundedFull,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(
                        AppIcons.notifications,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      if (hasAlertDot)
                        Positioned(
                          right: -1,
                          top: -1,
                          child: Container(
                            width: AppSpacing.sm,
                            height: AppSpacing.sm,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    width: 1,
                    height: AppSpacing.lg,
                    color: AppColors.border,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(AppIcons.flame, size: 17, color: flameColor),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    '$streak',
                    style: AppTypography.badge.copyWith(
                      color: isMilestoneStreak
                          ? AppColors.gold
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HunterStatusHeroCard extends StatelessWidget {
  final String displayName;
  final String? activeTitle;
  final AscensionTier tier;
  final AscensionTier? nextTier;
  final int level;
  final int currentXp;
  final int xpInto;
  final int levelSpan;
  final int xpToNext;
  final double levelProgress;
  final bool isMaxLevel;
  final bool isNearLevelUp;
  final VoidCallback onTap;

  const _HunterStatusHeroCard({
    required this.displayName,
    this.activeTitle,
    required this.tier,
    required this.nextTier,
    required this.level,
    required this.currentXp,
    required this.xpInto,
    required this.levelSpan,
    required this.xpToNext,
    required this.levelProgress,
    required this.isMaxLevel,
    required this.isNearLevelUp,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nextRankXpLeft = nextTier != null
        ? (totalXPForLevel(nextTier!.from) - currentXp).clamp(0, 9999999)
        : 0;

    return AppPressable(
      onTap: onTap,
      child: HudPanel(
        useHeroGradient: true,
        showBrackets: true,
        bracketColor: isNearLevelUp
            ? AppColors.rankViolet.withValues(alpha: 0.75)
            : AppColors.cyanActionBorder,
        borderColor: isNearLevelUp
            ? AppColors.rankViolet.withValues(alpha: 0.6)
            : AppColors.borderStrong,
        earnedGlowColor: isNearLevelUp ? AppColors.rankViolet : null,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                XpProgressRing(
                  progress: levelProgress,
                  size: AppSpacing.ringSizeHero,
                  strokeWidth: AppSpacing.progressBarThin,
                  progressColor: tier.color,
                  secondaryColor: AppColors.primary,
                  showEarnedGlow: isNearLevelUp,
                  center: TierCrestWidget(
                    level: level,
                    size: AppSpacing.crestSizeMd,
                    isCurrent: isNearLevelUp,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'STATUS WINDOW',
                        style: AppTypography.hudTag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        displayName,
                        style: AppTypography.headingMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        activeTitle != null && activeTitle!.trim().isNotEmpty
                            ? '${tier.name} • $activeTitle'
                            : isMaxLevel
                                ? '${tier.name} • Max Level Reached'
                                : '$xpToNext XP to Level ${level + 1}',
                        style: AppTypography.labelSmall.copyWith(
                          color: isNearLevelUp
                              ? AppColors.rankViolet
                              : AppColors.primary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LevelBadge(level: level, isEarned: isNearLevelUp),
                    const SizedBox(height: AppSpacing.xs),
                    RankBadge(rank: tier.rank, isEarned: isNearLevelUp),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ExpBar(
              xpIntoLevel: xpInto,
              xpForNextLevel: levelSpan,
              label: '${tier.name.toUpperCase()} ASCENSION EXP',
              animateCountUp: true,
            ),
            if (nextTier != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'NEXT RANK: ${nextTier!.rank.toUpperCase()} (LV. ${nextTier!.from})',
                    style: AppTypography.hudTag.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 9,
                    ),
                  ),
                  Text(
                    '$nextRankXpLeft XP left',
                    style: AppTypography.labelSmall.copyWith(
                      color: nextTier!.color,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HomeSkeletonBody extends StatelessWidget {
  const _HomeSkeletonBody();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      physics: AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.bottomNavClearance,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonLoader(width: 110, height: 12),
                  SizedBox(height: AppSpacing.xs),
                  SkeletonLoader(width: 200, height: 24),
                  SizedBox(height: AppSpacing.xs),
                  SkeletonLoader(width: 120, height: 14),
                ],
              ),
              SkeletonLoader(width: 88, height: AppSpacing.minTouchTarget),
            ],
          ),
          SizedBox(height: AppSpacing.lg),
          SkeletonLoader(height: 158),
          SizedBox(height: AppSpacing.md),
          DisciplineBentoSkeleton(),
          SizedBox(height: AppSpacing.md),
          SkeletonLoader(height: 196),
          SizedBox(height: AppSpacing.md),
          SkeletonLoader(height: 180),
        ],
      ),
    );
  }
}
