import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/hud_panel.dart';
import '../../habits/providers/habits_provider.dart';
import '../../habits/widgets/daily_checkin_sheet.dart';
import '../../habits/widgets/daily_history_sheet.dart';

class DailyStatusSummaryCard extends ConsumerWidget {
  const DailyStatusSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress =
        ref.watch(habitsNotifierProvider.select((s) => s.todayProgress));
    final notifier = ref.read(habitsNotifierProvider.notifier);

    return HudPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                AppIcons.sparkles,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  "TODAY'S CONDITION",
                  style: AppTypography.hudTag,
                ),
              ),
              _CompactHeaderAction(
                icon: AppIcons.calendar,
                label: 'History',
                onTap: () => DailyHistorySheet.show(context),
              ),
              const SizedBox(width: AppSpacing.xs),
              _CompactHeaderAction(
                icon: AppIcons.edit,
                label: 'Full Log',
                accent: true,
                onTap: () => DailyCheckInSheet.show(
                  context,
                  initialProgress: progress,
                  notifier: notifier,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Quick 1-tap Mood
          Text('MOOD', style: AppTypography.hudTag.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              _QuickMoodChip(
                label: 'Great',
                value: 'Great',
                selected: progress.mood == 'Great',
                onTap: () => notifier.saveDailyCheckIn(mood: 'Great'),
              ),
              const SizedBox(width: AppSpacing.xs),
              _QuickMoodChip(
                label: 'Good',
                value: 'Good',
                selected: progress.mood == 'Good',
                onTap: () => notifier.saveDailyCheckIn(mood: 'Good'),
              ),
              const SizedBox(width: AppSpacing.xs),
              _QuickMoodChip(
                label: 'Avg',
                value: 'Average',
                selected: progress.mood == 'Average',
                onTap: () => notifier.saveDailyCheckIn(mood: 'Average'),
              ),
              const SizedBox(width: AppSpacing.xs),
              _QuickMoodChip(
                label: 'Low',
                value: 'Bad',
                selected: progress.mood == 'Bad',
                onTap: () => notifier.saveDailyCheckIn(mood: 'Bad'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Quick 1-tap Energy (1-5)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ENERGY',
                style: AppTypography.hudTag.copyWith(color: AppColors.textMuted),
              ),
              Text(
                progress.energy != null ? '${progress.energy}/5' : 'Tap to log',
                style: AppTypography.labelSmall.copyWith(
                  color: progress.energy != null
                      ? AppColors.gold
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: List.generate(5, (idx) {
              final level = idx + 1;
              final filled = progress.energy != null && level <= progress.energy!;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: idx < 4 ? AppSpacing.xs : 0),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      notifier.saveDailyCheckIn(energy: level);
                    },
                    borderRadius: AppSpacing.roundedSm,
                    child: Container(
                      height: AppSpacing.minTouchTarget,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: filled
                            ? AppColors.warningMuted
                            : AppColors.surface2,
                        borderRadius: AppSpacing.roundedSm,
                        border: Border.all(
                          color: filled
                              ? AppColors.gold.withValues(alpha: 0.65)
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        '$level',
                        style: AppTypography.badge.copyWith(
                          color: filled ? AppColors.gold : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),

          if (progress.sleepQuality != null ||
              progress.weightKg != null ||
              progress.learningHours > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (progress.sleepQuality != null)
                  _MetricChip(
                    label: 'Sleep ${progress.sleepQuality}/5',
                    color: AppColors.rankViolet,
                  ),
                if (progress.weightKg != null)
                  _MetricChip(
                    label: '${progress.weightKg!.toStringAsFixed(1)} kg',
                    color: AppColors.success,
                  ),
                if (progress.learningHours > 0)
                  _MetricChip(
                    label: 'Focus ${progress.learningHours.toStringAsFixed(1)}h',
                    color: AppColors.primary,
                  ),
              ],
            ),
          ],

          if (progress.notes.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: AppSpacing.roundedSm,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Text(
                progress.notes,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompactHeaderAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;

  const _CompactHeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedSm,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent ? AppColors.primaryMuted : AppColors.surface2,
          borderRadius: AppSpacing.roundedSm,
          border: Border.all(
            color: accent
                ? AppColors.primary.withValues(alpha: 0.45)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: accent ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: accent ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickMoodChip extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  const _QuickMoodChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: AppSpacing.roundedSm,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryMuted : AppColors.surface2,
            borderRadius: AppSpacing.roundedSm,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: selected ? AppColors.primary : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MetricChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: AppSpacing.roundedSm,
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(color: color),
      ),
    );
  }
}
