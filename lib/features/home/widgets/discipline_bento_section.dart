import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../../widgets/week_consistency_strip.dart';

class DisciplineBentoSection extends StatelessWidget {
  final bool isLoading;
  final String? errorMessage;
  final int streak;
  final int shields;
  final bool isMilestoneStreak;
  final List<WeekDayEntry> weekEntries;
  final VoidCallback onRetry;
  final VoidCallback onOpenHabits;

  const DisciplineBentoSection({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.streak,
    required this.shields,
    required this.isMilestoneStreak,
    required this.weekEntries,
    required this.onRetry,
    required this.onOpenHabits,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const DisciplineBentoSkeleton();
    }

    final Color flameColor = isMilestoneStreak
        ? AppColors.gold
        : streak > 0
            ? AppColors.orange
            : AppColors.textMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 3,
                child: _StreakBentoTile(
                  streak: streak,
                  flameColor: flameColor,
                  isMilestoneStreak: isMilestoneStreak,
                  onTap: onOpenHabits,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: _ShieldsBentoTile(
                  shields: shields,
                  onTap: onOpenHabits,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        HudPanel(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WeekConsistencyStrip(
                days: weekEntries,
                title: 'THIS WEEK',
                onTap: onOpenHabits,
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                const Divider(height: 1, color: AppColors.borderSubtle),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    const Icon(
                      AppIcons.errorOutline,
                      size: 14,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Could not sync latest habit log',
                        style: AppTypography.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: onRetry,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(
                          AppSpacing.minTouchTarget,
                          AppSpacing.minTouchTarget,
                        ),
                      ),
                      child: Text(
                        'Retry',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _StreakBentoTile extends StatelessWidget {
  final int streak;
  final Color flameColor;
  final bool isMilestoneStreak;
  final VoidCallback onTap;

  const _StreakBentoTile({
    required this.streak,
    required this.flameColor,
    required this.isMilestoneStreak,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      child: HudPanel(
        backgroundColor: AppColors.surface1,
        borderColor: isMilestoneStreak
            ? AppColors.gold.withValues(alpha: 0.5)
            : AppColors.border,
        earnedGlowColor: isMilestoneStreak ? AppColors.gold : null,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: AppSpacing.iconBoxSm,
                    height: AppSpacing.iconBoxSm,
                    decoration: BoxDecoration(
                      color: flameColor.withValues(alpha: 0.14),
                      borderRadius: AppSpacing.roundedSm,
                      border: Border.all(
                        color: flameColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(AppIcons.flame, size: 18, color: flameColor),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      isMilestoneStreak ? 'MILESTONE' : 'DAY STREAK',
                      style: AppTypography.hudTag.copyWith(
                        color: isMilestoneStreak
                            ? AppColors.gold
                            : AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  AppCountUpText(
                    target: streak,
                    style: AppTypography.displayMedium.copyWith(
                      color: isMilestoneStreak
                          ? AppColors.gold
                          : AppColors.textPrimary,
                    ),
                    maxLines: 1,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      streak == 1 ? 'day' : 'days',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                isMilestoneStreak
                    ? 'Streak milestone unlocked'
                    : streak > 0
                        ? 'Keep your daily chain alive'
                        : 'Complete a habit to start',
                style: AppTypography.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShieldsBentoTile extends StatelessWidget {
  final int shields;
  final VoidCallback onTap;

  const _ShieldsBentoTile({
    required this.shields,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      child: HudPanel(
        backgroundColor: AppColors.surface1,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    AppIcons.shield,
                    size: 18,
                    color: shields > 0
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'SHIELDS',
                      style: AppTypography.hudTag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppCountUpText(
                target: shields,
                suffix: '/3',
                style: AppTypography.displayMedium.copyWith(
                  color: shields > 0
                      ? AppColors.primary
                      : AppColors.textPrimary,
                ),
                maxLines: 1,
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: List.generate(3, (i) {
                  final filled = i < shields;
                  return Expanded(
                    child: Container(
                      height: AppSpacing.progressBarThin,
                      margin: EdgeInsets.only(
                        right: i < 2 ? AppSpacing.xs : 0,
                      ),
                      decoration: BoxDecoration(
                        color: filled ? AppColors.primary : AppColors.surface3,
                        borderRadius: AppSpacing.roundedFull,
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DisciplineBentoSkeleton extends StatelessWidget {
  const DisciplineBentoSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(flex: 3, child: SkeletonLoader(height: 120)),
            SizedBox(width: AppSpacing.sm),
            Expanded(flex: 2, child: SkeletonLoader(height: 120)),
          ],
        ),
        SizedBox(height: AppSpacing.sm),
        SkeletonLoader(height: 96),
      ],
    );
  }
}

