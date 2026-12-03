import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/rank_badge.dart';
import '../providers/hunter_provider.dart';
import '../screens/hunter_quest_screen.dart';
import '../utils/quest_navigation.dart';

class HunterQuestCard extends ConsumerWidget {
  const HunterQuestCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(hunterNotifierProvider);
    final quest = state.todayQuest;

    if (state.isLoading && quest == null) {
      return const HudPanel(
        useHeroGradient: true,
        child: SizedBox(
          height: 120,
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ),
      );
    }

    if (quest == null) {
      return const SizedBox.shrink();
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
      statusLabel = 'DAILY TRIAL';
      primaryCtaText = 'BEGIN TRIAL';
    }

    return HudPanel(
      useHeroGradient: true,
      showBrackets: true,
      bracketColor: quest.isCompleted
          ? AppColors.success.withValues(alpha: 0.65)
          : canClaim
              ? AppColors.rankViolet.withValues(alpha: 0.7)
              : AppColors.borderStrong,
      borderColor: quest.isCompleted
          ? AppColors.success.withValues(alpha: 0.45)
          : canClaim
              ? AppColors.rankViolet.withValues(alpha: 0.55)
              : AppColors.borderStrong,
      earnedGlowColor: quest.isCompleted
          ? AppColors.success
          : canClaim
              ? AppColors.rankViolet
              : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    statusLabel,
                    style: AppTypography.hudTag.copyWith(
                      color: quest.isCompleted
                          ? AppColors.success
                          : canClaim
                              ? AppColors.rankViolet
                              : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  RankBadge(
                    rank: quest.rank,
                    isEarned: quest.isCompleted,
                  ),
                ],
              ),
              Text(
                '+${quest.rewardXp} XP',
                style: AppTypography.badge.copyWith(
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            quest.title,
            style: AppTypography.headingLarge,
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
                    Icons.calendar_today_rounded,
                    size: 12,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'ACTIVE PLAN • ${quest.linkedDayName ?? quest.title}',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          Text(
            quest.isCompleted
                ? 'All mandatory trials fulfilled.'
                : '$completedCount/${quest.items.length} tasks • ~$estMinutes min',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppSpacing.roundedFull,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.bgMain,
              valueColor: AlwaysStoppedAnimation<Color>(
                quest.isCompleted ? AppColors.success : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppPulse(
            active: canClaim,
            child: PrimaryButton(
              text: primaryCtaText,
              icon: quest.isCompleted
                  ? Icons.check_circle_outline_rounded
                  : canClaim
                      ? Icons.military_tech_rounded
                      : Icons.play_arrow_rounded,
              onPressed: () {
                if (quest.isPlanLinked &&
                    !quest.isCompleted &&
                    !quest.isFailed &&
                    !canClaim) {
                  openTodayTrainingSession(context, ref, quest: quest);
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const HunterQuestScreen(),
                    ),
                  );
                }
              },
            ),
          ),
          if (!quest.isCompleted) ...[
            const SizedBox(height: AppSpacing.xs),
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const HunterQuestScreen(),
                    ),
                  );
                },
                child: Text(
                  'View Mission Briefing',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
