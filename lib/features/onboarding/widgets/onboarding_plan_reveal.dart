import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../services/onboarding_service.dart';

class OnboardingPlanReveal extends StatelessWidget {
  final GeneratedPlanModel plan;
  final int sessionMinutes;
  final bool isBusy;
  final VoidCallback onAcceptPlan;
  final VoidCallback onAdjustDays;

  const OnboardingPlanReveal({
    super.key,
    required this.plan,
    required this.sessionMinutes,
    required this.isBusy,
    required this.onAcceptPlan,
    required this.onAdjustDays,
  });

  static const List<String> _shortWeekdays = [
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];

  static String _dayShort(int weekday) {
    if (weekday >= 1 && weekday <= 7) return _shortWeekdays[weekday - 1];
    return 'D$weekday';
  }

  @override
  Widget build(BuildContext context) {
    final trainingDays = plan.days.where((d) => !d.isRest).toList();
    final restCount = plan.days.length - trainingDays.length;
    final firstTrain = trainingDays.isNotEmpty
        ? trainingDays.first
        : (plan.days.isNotEmpty ? plan.days.first : null);
    final trainingWeekdaySet = {
      for (final d in trainingDays) d.weekday,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Hero System Blueprint Header
        HudPanel(
          useHeroGradient: true,
          showBrackets: true,
          bracketColor: AppColors.cyanActionBorder,
          borderColor: AppColors.borderStrong,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [AppColors.earnedGlow(AppColors.primary)],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'PROTOCOL GENERATED',
                      style: AppTypography.hudTag.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryMuted,
                      borderRadius: AppSpacing.roundedFull,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      plan.isStarterPlan
                          ? 'STARTER PROTOCOL'
                          : plan.splitType.toUpperCase(),
                      style: AppTypography.hudTag.copyWith(
                        color: AppColors.primary,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(plan.name, style: AppTypography.headingLarge),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  _MetaPill(
                    icon: AppIcons.training,
                    label: '${trainingDays.length} Training Days',
                    color: AppColors.primary,
                  ),
                  _MetaPill(
                    icon: AppIcons.sparkles,
                    label: '$restCount Recovery',
                    color: AppColors.success,
                  ),
                  _MetaPill(
                    icon: AppIcons.timer,
                    label: '${sessionMinutes}m / Session',
                    color: AppColors.gold,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 2. 7-Day Weekly Rhythm Overview
        HudPanel(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.xs,
                  bottom: AppSpacing.xs,
                ),
                child: Text('WEEKLY CADENCE', style: AppTypography.hudTag),
              ),
              Row(
                children: List.generate(7, (idx) {
                  final wd = idx + 1;
                  final isTrain = trainingWeekdaySet.contains(wd);
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: idx < 6 ? 4 : 0),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isTrain
                            ? AppColors.primaryMuted
                            : AppColors.surface2,
                        borderRadius: AppSpacing.roundedSm,
                        border: Border.all(
                          color: isTrain
                              ? AppColors.primary.withValues(alpha: 0.55)
                              : AppColors.borderSubtle,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _shortWeekdays[idx],
                            style: AppTypography.hudTag.copyWith(
                              fontSize: 9,
                              color: isTrain
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isTrain
                                  ? AppColors.primary
                                  : AppColors.textMuted.withValues(alpha: 0.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        if (plan.cautionMessage.isNotEmpty) ...[
          HudPanel(
            borderColor: AppColors.gold.withValues(alpha: 0.55),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  AppIcons.errorOutline,
                  size: 18,
                  color: AppColors.gold,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    plan.cautionMessage,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.gold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // 3. Detailed Split Day Cards
        Text('SPLIT BREAKDOWN', style: AppTypography.hudTag),
        const SizedBox(height: AppSpacing.sm),
        ...plan.days.map(
          (d) => _SplitDayCard(
            dayLabel: _dayShort(d.weekday),
            day: d,
          ),
        ),

        if (firstTrain != null) ...[
          const SizedBox(height: AppSpacing.sm),
          HudPanel(
            borderColor: AppColors.rankViolet.withValues(alpha: 0.5),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.rankViolet.withValues(alpha: 0.16),
                    borderRadius: AppSpacing.roundedSm,
                    border: Border.all(
                      color: AppColors.rankViolet.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Icon(
                    AppIcons.play,
                    size: 18,
                    color: AppColors.rankViolet,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FIRST TRIAL PREVIEW',
                        style: AppTypography.hudTag.copyWith(
                          color: AppColors.rankViolet,
                          fontSize: 9,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        firstTrain.name,
                        style: AppTypography.titleMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],

        if (plan.disclaimer.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            plan.disclaimer,
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
        ],

        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          text: 'Accept plan',
          icon: AppIcons.check,
          isLoading: isBusy,
          onPressed: onAcceptPlan,
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          text: 'Adjust days',
          icon: AppIcons.calendar,
          onPressed: onAdjustDays,
        ),
      ],
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppSpacing.roundedFull,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _SplitDayCard extends StatelessWidget {
  final String dayLabel;
  final GeneratedPlanDayModel day;

  const _SplitDayCard({
    required this.dayLabel,
    required this.day,
  });

  @override
  Widget build(BuildContext context) {
    final isRest = day.isRest;
    final accent = isRest ? AppColors.success : AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isRest ? AppColors.surface1 : AppColors.surface2,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(
          color: isRest
              ? AppColors.borderSubtle
              : AppColors.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: AppSpacing.roundedSm,
                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                ),
                child: Text(
                  dayLabel,
                  style: AppTypography.badge.copyWith(
                    color: accent,
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  day.name,
                  style: AppTypography.titleMedium.copyWith(
                    color: isRest
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                isRest ? 'REST' : '${day.exerciseNames.length} EX',
                style: AppTypography.hudTag.copyWith(
                  color: accent,
                  fontSize: 9,
                ),
              ),
            ],
          ),
          if (!isRest && day.exerciseNames.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: day.exerciseNames
                  .map(
                    (ex) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bgMain,
                        borderRadius: AppSpacing.roundedSm,
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Text(
                        ex,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ] else if (isRest) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Active recovery, light mobility & daily habits',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
