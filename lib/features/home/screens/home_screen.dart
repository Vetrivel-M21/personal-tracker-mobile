import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/user_model.dart';
import '../../../widgets/athletic_header.dart';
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
import '../../system/providers/hunter_provider.dart';
import '../../system/screens/hunter_profile_screen.dart';
import '../../system/screens/hunter_quest_screen.dart';
import '../../system/widgets/hunter_quest_card.dart';
import '../widgets/discipline_bento_section.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static String _greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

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
    for (int lvl = 10; lvl <= 90; lvl += 10) {
      if (lvl > currentLevel && targets.length < 4) {
        targets.add(lvl);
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
    final authState = ref.watch(authNotifierProvider);
    final user = authState.user;
    final habitsState = ref.watch(habitsNotifierProvider);
    final hunterState = ref.watch(hunterNotifierProvider);

    final now = DateTime.now();
    final greeting = '${_greetingForHour(now.hour)}, ${_firstName(user)}';
    final dateLine = _formattedDate(now);

    final xp = user?.xp ?? 0;
    final level = levelFromXP(xp);
    final tier = tierForLevel(level);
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

    final quest = hunterState.todayQuest;
    final todayQuestCompleted = quest?.isCompleted ?? false;
    final hasPendingTrialAlert = quest != null && !quest.isCompleted;
    final streak = habitsState.streakStats.currentStreak;
    final shields = habitsState.streakStats.shieldsRemaining;
    final isMilestoneStreak = streak >= 7;
    final weekEntries = habitsState.buildCurrentWeekEntries(
      nowOverride: now,
      todayQuestCompleted: todayQuestCompleted,
    );
    final milestones = _upcomingMilestoneLevels(level);

    Future<void> refreshAll() async {
      await Future.wait([
        ref.read(hunterNotifierProvider.notifier).load(),
        ref.read(habitsNotifierProvider.notifier).loadTodayData(),
        ref.read(authNotifierProvider.notifier).checkAuthStatus(),
      ]);
    }

    if (authState.status == AuthStatus.error && user == null) {
      return Scaffold(
        backgroundColor: AppColors.bgMain,
        body: SafeArea(
          child: EmptyState(
            icon: AppIcons.errorOutline,
            title: 'Unable to Load Dashboard',
            description: authState.errorMessage ??
                'Please check your connection and retry.',
            buttonText: 'Retry',
            onButtonPressed: () =>
                ref.read(authNotifierProvider.notifier).checkAuthStatus(),
          ),
        ),
      );
    }

    final isInitialLoad =
        authState.status == AuthStatus.loading && user == null;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface2,
          onRefresh: refreshAll,
          child: isInitialLoad
              ? const _HomeSkeletonBody()
              : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(
                    bottom: AppSpacing.bottomNavClearance,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppStaggeredEntrance(
                        index: 0,
                        child: AthleticHeader(
                          title: greeting,
                          subtitle: dateLine,
                          trailing: _HeaderStatusChip(
                            streak: streak,
                            isMilestoneStreak: isMilestoneStreak,
                            hasAlertDot: hasPendingTrialAlert,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const HunterQuestScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppStaggeredEntrance(
                              index: 1,
                              child: _HunterStatusHeroCard(
                                displayName:
                                    (user?.displayName.isNotEmpty ?? false)
                                        ? user!.displayName
                                        : 'Hunter',
                                tier: tier,
                                level: level,
                                xpInto: xpInto,
                                levelSpan: levelSpan,
                                xpToNext: xpToNext,
                                levelProgress: levelProgress,
                                isMaxLevel: isMaxLevel,
                                isNearLevelUp: isNearLevelUp,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const HunterProfileScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            const AppStaggeredEntrance(
                              index: 2,
                              child: HunterQuestCard(),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            AppStaggeredEntrance(
                              index: 3,
                              child: DisciplineBentoSection(
                                isLoading: habitsState.isLoading &&
                                    habitsState.habits.isEmpty &&
                                    habitsState.weekProgressByDate.isEmpty,
                                errorMessage: habitsState.errorMessage,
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
                            const SizedBox(height: AppSpacing.xl),

                            AppStaggeredEntrance(
                              index: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SectionHeader(
                                    title: 'NEXT ON THE PATH',
                                    actionLabel: 'Full Path',
                                    onActionTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const AscensionPathScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          for (int i = 0;
                                              i < milestones.length;
                                              i++) ...[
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
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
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
  final AscensionTier tier;
  final int level;
  final int xpInto;
  final int levelSpan;
  final int xpToNext;
  final double levelProgress;
  final bool isMaxLevel;
  final bool isNearLevelUp;
  final VoidCallback onTap;

  const _HunterStatusHeroCard({
    required this.displayName,
    required this.tier,
    required this.level,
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
    return AppPressable(
      onTap: onTap,
      child: HudPanel(
        backgroundColor: AppColors.surface1,
        borderColor: isNearLevelUp
            ? AppColors.rankViolet.withValues(alpha: 0.6)
            : AppColors.border,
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
                  progressColor: AppColors.primary,
                  secondaryColor: AppColors.cyanLight,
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
                        'HUNTER STATUS',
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
                        isMaxLevel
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
                  SkeletonLoader(width: 180, height: 24),
                  SizedBox(height: AppSpacing.xs),
                  SkeletonLoader(width: 110, height: 14),
                ],
              ),
              SkeletonLoader(width: 88, height: AppSpacing.minTouchTarget),
            ],
          ),
          SizedBox(height: AppSpacing.lg),
          SkeletonLoader(height: 148),
          SizedBox(height: AppSpacing.lg),
          SkeletonLoader(height: 204),
          SizedBox(height: AppSpacing.lg),
          DisciplineBentoSkeleton(),
          SizedBox(height: AppSpacing.xl),
          SkeletonLoader(width: 140, height: 14),
          SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(child: SkeletonLoader(height: 152)),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: SkeletonLoader(height: 152)),
            ],
          ),
        ],
      ),
    );
  }
}
