import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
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
      return Container(
        height: 110,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.bgCardSolid,
          borderRadius: AppSpacing.roundedLg,
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
      );
    }

    if (quest == null) {
      return const SizedBox.shrink();
    }

    int completedCount = 0;
    for (final itm in quest.items) {
      if (itm.currentCount >= itm.targetCount) completedCount++;
    }
    final progress = quest.items.isNotEmpty ? completedCount / quest.items.length : 0.0;

    final String subtitleText;
    final String ctaLabel;
    if (quest.isCompleted) {
      subtitleText = 'Quest Cleared! Daily trials satisfied.';
      ctaLabel = 'View Trial';
    } else if (quest.allItemsFinished) {
      subtitleText = 'All trials complete — ready to claim!';
      ctaLabel = 'Claim Rewards';
    } else if (quest.isInProgress) {
      subtitleText = 'Continue Training • $completedCount/${quest.items.length} tasks';
      ctaLabel = 'Start Session';
    } else {
      subtitleText = 'Begin Trial • $completedCount/${quest.items.length} tasks';
      ctaLabel = 'Start Session';
    }

    return InkWell(
      borderRadius: AppSpacing.roundedLg,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const HunterQuestScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.bgCardSolid,
          borderRadius: AppSpacing.roundedLg,
          border: Border.all(
            color: quest.isCompleted
                ? AppColors.success.withValues(alpha: 0.6)
                : AppColors.primary.withValues(alpha: 0.4),
          ),
          boxShadow: [
            BoxShadow(
              color: quest.isCompleted
                  ? AppColors.success.withValues(alpha: 0.08)
                  : AppColors.primary.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: quest.isCompleted
                            ? AppColors.successMuted
                            : AppColors.primaryMuted,
                        borderRadius: AppSpacing.roundedSm,
                        border: Border.all(
                          color: quest.isCompleted
                              ? AppColors.success.withValues(alpha: 0.4)
                              : AppColors.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        'DAILY QUEST',
                        style: AppTypography.labelSmall.copyWith(
                          color: quest.isCompleted ? AppColors.success : AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    RankBadge(rank: quest.rank),
                  ],
                ),
                Text(
                  '+${quest.rewardXp} XP',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              quest.title,
              style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
            ),
            if (quest.isPlanLinked) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, size: 12, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Plan Day: ${quest.linkedDayName ?? quest.title}',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Text(
              subtitleText,
              style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: AppSpacing.roundedSm,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppColors.bgMain,
                valueColor: AlwaysStoppedAnimation<Color>(
                  quest.isCompleted ? AppColors.success : AppColors.primary,
                ),
              ),
            ),
            if (!quest.isCompleted) ...[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        quest.allItemsFinished ? AppColors.secondary : AppColors.primary,
                    foregroundColor:
                        quest.allItemsFinished ? AppColors.white : AppColors.bgMain,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: const Size(0, 34),
                    shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedSm),
                  ),
                  onPressed: () {
                    if (quest.allItemsFinished) {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const HunterQuestScreen()),
                      );
                    } else {
                      openTodayTrainingSession(context, ref, quest: quest);
                    }
                  },
                  icon: Icon(
                    quest.allItemsFinished
                        ? Icons.military_tech_rounded
                        : Icons.play_arrow_rounded,
                    size: 16,
                  ),
                  label: Text(
                    ctaLabel,
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: quest.allItemsFinished ? AppColors.white : AppColors.bgMain,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
