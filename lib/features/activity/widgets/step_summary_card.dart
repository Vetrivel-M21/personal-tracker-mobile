import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../providers/activity_provider.dart';
import '../screens/activity_summary_screen.dart';

class StepSummaryCard extends ConsumerStatefulWidget {
  const StepSummaryCard({super.key});

  @override
  ConsumerState<StepSummaryCard> createState() => _StepSummaryCardState();
}

class _StepSummaryCardState extends ConsumerState<StepSummaryCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(activityNotifierProvider.notifier).initialize();
      }
    });
  }

  Future<void> _promptEnableStepTracking() async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.roundedLg,
          side: const BorderSide(color: AppColors.borderStrong),
        ),
        title: Text('Enable Step Tracking', style: AppTypography.headingMedium),
        content: Text(
          'E-Ranker uses your device\'s on-device step sensor (Physical Activity permission) to count daily steps and active minutes. No GPS path is tracked.',
          style: AppTypography.bodyMedium
              .copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Continue',
              style: AppTypography.button.copyWith(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
    if (approved == true && mounted) {
      await ref.read(activityNotifierProvider.notifier).enableStepTracking();
    }
  }

  void _openSummary() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ActivitySummaryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activity = ref.watch(activityNotifierProvider);
    final today = activity.today;
    final stepColor =
        today.stepGoalMet ? AppColors.success : AppColors.primary;
    final activeColor =
        today.activeGoalMet ? AppColors.success : AppColors.gold;
    final pct = (today.stepProgress * 100).round();

    return Semantics(
      label:
          'Daily steps ${today.steps} of ${today.stepGoal}, active time ${today.activeMinutes} of ${today.activeGoalMinutes} minutes',
      child: HudPanel(
        useHeroGradient: true,
        showBrackets: true,
        bracketColor: stepColor.withValues(alpha: 0.7),
        borderColor: stepColor.withValues(alpha: 0.35),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: stepColor.withValues(alpha: 0.14),
                        borderRadius: AppSpacing.roundedSm,
                      ),
                      child: Icon(AppIcons.activity, size: 15, color: stepColor),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'DAILY STEPS & ACTIVE TIME',
                      style: AppTypography.hudTag.copyWith(
                        color: stepColor,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  borderRadius: AppSpacing.roundedFull,
                  onTap: _openSummary,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Summary',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Icon(
                            AppIcons.chevronRight,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            InkWell(
              borderRadius: AppSpacing.roundedMd,
              onTap: _openSummary,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    SizedBox(
                      width: 74,
                      height: 74,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 74,
                            height: 74,
                            child: CircularProgressIndicator(
                              value: today.stepProgress,
                              strokeWidth: 7,
                              backgroundColor: AppColors.surface2,
                              color: stepColor,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$pct%',
                                style: AppTypography.labelMedium.copyWith(
                                  color: stepColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'GOAL',
                                style: AppTypography.hudTag.copyWith(
                                  fontSize: 9,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${today.steps}',
                                style: AppTypography.statNumber,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '/ ${today.stepGoal} steps',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Active Time',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '${today.activeMinutes} / ${today.activeGoalMinutes} min',
                                style: AppTypography.labelSmall.copyWith(
                                  color: activeColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: AppSpacing.roundedFull,
                            child: LinearProgressIndicator(
                              value: today.activeProgress,
                              minHeight: 5,
                              backgroundColor: AppColors.surface2,
                              color: activeColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: 4,
                            children: [
                              _MetricChip(
                                icon: AppIcons.activity,
                                label: '${today.distanceKm.toStringAsFixed(1)} km',
                                color: AppColors.textSecondary,
                              ),
                              _MetricChip(
                                icon: AppIcons.flame,
                                label: '${today.caloriesKcal} kcal',
                                color: AppColors.gold,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!activity.hasPermission) ...[
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(
                text: 'Enable Live Step Tracking',
                icon: AppIcons.activity,
                onPressed: _promptEnableStepTracking,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetricChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: AppSpacing.roundedFull,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
