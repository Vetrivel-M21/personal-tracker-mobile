import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/rank_badge.dart';
import '../../../widgets/skeleton_loader.dart';
import '../providers/hunter_provider.dart';
import '../screens/hunter_quest_screen.dart';
import '../utils/quest_navigation.dart';

class HunterQuestCard extends ConsumerWidget {
  const HunterQuestCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(hunterNotifierProvider);
    final quest = state.todayQuest;
    final reduce = AppMotion.reduceMotion(context);

    if (state.isLoading && quest == null) {
      return const HudPanel(
        useHeroGradient: true,
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SkeletonLoader(width: 120, height: 18),
                SkeletonLoader(width: 68, height: 22),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            SkeletonLoader(width: 210, height: 24),
            SizedBox(height: AppSpacing.sm),
            SkeletonLoader(width: 150, height: 14),
            SizedBox(height: AppSpacing.md),
            SkeletonLoader(height: AppSpacing.progressBarHeight),
            SizedBox(height: AppSpacing.lg),
            SkeletonLoader(height: AppSpacing.minTouchTarget),
          ],
        ),
      );
    }

    if (quest == null) {
      return HudPanel(
        padding: EdgeInsets.zero,
        child: EmptyState(
          icon: AppIcons.challenge,
          title: state.errorMessage != null
              ? 'Trial Unavailable'
              : 'No Trial Assigned',
          description: state.errorMessage != null
              ? 'Could not sync today\'s trial. Check your connection and retry.'
              : 'Today\'s daily trial hasn\'t been generated yet.',
          buttonText: 'Retry',
          onButtonPressed: () =>
              ref.read(hunterNotifierProvider.notifier).load(),
        ),
      );
    }

    int completedCount = 0;
    for (final itm in quest.items) {
      if (itm.currentCount >= itm.targetCount) completedCount++;
    }
    final progress =
        quest.items.isNotEmpty ? completedCount / quest.items.length : 0.0;
    final estMinutes = (quest.items.length * 7).clamp(10, 60);
    final canClaim = quest.allItemsFinished && !quest.isCompleted;

    final String statusLabel;
    final String primaryCtaText;
    if (quest.isCompleted) {
      statusLabel = 'TRIAL CLEARED';
      primaryCtaText = 'TRIAL CLEARED (+${quest.rewardXp} XP)';
    } else if (canClaim) {
      statusLabel = 'READY TO CLAIM';
      primaryCtaText = 'CLAIM REWARDS (+${quest.rewardXp} XP)';
    } else if (quest.isInProgress) {
      statusLabel = 'IN PROGRESS';
      primaryCtaText = 'CONTINUE TRAINING';
    } else if (quest.isFailed) {
      statusLabel = 'TRIAL EXPIRED';
      primaryCtaText = 'REVIEW TRIAL';
    } else {
      statusLabel = "TODAY'S TRIAL";
      primaryCtaText = 'BEGIN TRIAL';
    }

    final Color accentColor = quest.isCompleted
        ? AppColors.success
        : canClaim
            ? AppColors.rankViolet
            : AppColors.primary;

    final Color borderColor = quest.isCompleted
        ? AppColors.success.withValues(alpha: 0.55)
        : canClaim
            ? AppColors.rankViolet.withValues(alpha: 0.65)
            : AppColors.cyanActionBorder;

    void openBriefing() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const HunterQuestScreen(),
        ),
      );
    }

    return HudPanel(
      useHeroGradient: true,
      showBrackets: true,
      borderWidth: 1.5,
      bracketColor: accentColor.withValues(alpha: 0.8),
      borderColor: borderColor,
      earnedGlowColor:
          (quest.isCompleted || canClaim) ? accentColor : null,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPressable(
            onTap: openBriefing,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: AppSpacing.sm,
                      height: AppSpacing.sm,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          Text(
                            statusLabel,
                            style: AppTypography.hudTag.copyWith(
                              color: accentColor,
                            ),
                          ),
                          RankBadge(
                            rank: quest.rank,
                            isEarned: quest.isCompleted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningMuted,
                        borderRadius: AppSpacing.roundedFull,
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '+${quest.rewardXp} XP',
                            style: AppTypography.badge.copyWith(
                              color: AppColors.gold,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          const Icon(
                            AppIcons.chevronRight,
                            size: 14,
                            color: AppColors.gold,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  quest.title,
                  style: AppTypography.displayMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (quest.isPlanLinked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      children: [
                        const Icon(
                          AppIcons.calendar,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'ACTIVE PLAN • ${quest.linkedDayName ?? quest.title}',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        quest.isCompleted
                            ? 'All mandatory trials fulfilled.'
                            : '$completedCount/${quest.items.length} tasks • ~$estMinutes min',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${(progress * 100).round()}%',
                      style: AppTypography.badge.copyWith(color: accentColor),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  height: AppSpacing.progressBarHeight,
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppColors.bgMain,
                    borderRadius: AppSpacing.roundedFull,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: progress),
                    duration: reduce ? Duration.zero : AppMotion.ring,
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: value,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: quest.isCompleted || canClaim
                                ? null
                                : AppColors.cyanActionGradient,
                            color: quest.isCompleted || canClaim
                                ? accentColor
                                : null,
                            borderRadius: AppSpacing.roundedFull,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppPulse(
            active: canClaim,
            child: PrimaryButton(
              text: primaryCtaText,
              icon: quest.isCompleted
                  ? AppIcons.checkCircle
                  : canClaim
                      ? AppIcons.award
                      : AppIcons.play,
              onPressed: () {
                if (quest.isPlanLinked &&
                    !quest.isCompleted &&
                    !quest.isFailed &&
                    !canClaim) {
                  openTodayTrainingSession(context, ref, quest: quest);
                } else {
                  openBriefing();
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

