import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../features/path/models/ascension_models.dart';
import '../features/path/widgets/tier_crest_painter.dart';
import 'hud_panel.dart';
import 'rank_badge.dart';

/// Compact horizontal milestone card showing crest, level, rank, XP progress,
/// and remaining XP for an upcoming or unlocked Ascension milestone.
class MilestonePreviewCard extends StatelessWidget {
  final int targetLevel;
  final int currentLevel;
  final int currentXp;
  final VoidCallback onTap;

  const MilestonePreviewCard({
    super.key,
    required this.targetLevel,
    required this.currentLevel,
    required this.currentXp,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tier = tierForLevel(targetLevel);
    final targetXp = totalXPForLevel(targetLevel);
    final remainingXp = (targetXp - currentXp).clamp(0, targetXp);
    final progress =
        targetXp > 0 ? (currentXp / targetXp).clamp(0.0, 1.0) : 1.0;
    final isUnlocked = currentLevel >= targetLevel;
    final isNext = targetLevel == currentLevel + 1;

    return SizedBox(
      width: AppSpacing.milestoneCardWidth,
      child: AppPressable(
        onTap: onTap,
        child: HudPanel(
          backgroundColor: AppColors.surface1,
          borderColor: isNext
              ? AppColors.primary.withValues(alpha: 0.45)
              : AppColors.border,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TierCrestWidget(
                    level: targetLevel,
                    size: AppSpacing.crestSizeSm,
                    isLocked: !isUnlocked && !isNext,
                  ),
                  RankBadge(rank: tier.rank, isEarned: isUnlocked),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Level $targetLevel',
                style: AppTypography.headingSmall.copyWith(
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                tier.name,
                style: AppTypography.bodySmall.copyWith(color: tier.color),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppSpacing.roundedFull,
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: AppSpacing.progressBarThin,
                  backgroundColor: AppColors.bgMain,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isNext ? AppColors.primary : tier.color,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                isUnlocked ? 'Unlocked' : '$remainingXp XP left',
                style: AppTypography.labelSmall.copyWith(
                  color: isUnlocked
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

