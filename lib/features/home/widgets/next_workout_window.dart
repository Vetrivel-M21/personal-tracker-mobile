import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../habits/providers/habits_provider.dart';
import '../../system/providers/hunter_provider.dart';
import '../../tools/screens/focus_tools_screen.dart';
import '../../workouts/providers/workouts_provider.dart';
import '../../workouts/screens/log_session_screen.dart';
import '../../workouts/screens/workout_splits_screen.dart';

class NextWorkoutWindow extends ConsumerWidget {
  const NextWorkoutWindow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading =
        ref.watch(workoutsNotifierProvider.select((s) => s.isLoading));
    final activeSplit =
        ref.watch(workoutsNotifierProvider.select((s) => s.activeSplit));
    final recentSessions =
        ref.watch(workoutsNotifierProvider.select((s) => s.recentSessions));
    final questSplitDayId = ref.watch(
      hunterNotifierProvider.select((s) => s.todayQuest?.splitDayId),
    );

    if (isLoading && activeSplit == null && recentSessions.isEmpty) {
      return const SkeletonLoader(height: 140);
    }

    final todayStr = HabitsState.formatHabitDate(DateTime.now());
    final todaySessions =
        recentSessions.where((s) => s.sessionDate == todayStr).toList();
    final completedToday = todaySessions.isNotEmpty;

    if (activeSplit == null || activeSplit.days.isEmpty) {
      return HudPanel(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  AppIcons.training,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text('NEXT WORKOUT', style: AppTypography.hudTag),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No Training Split Active',
              style: AppTypography.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Activate a workout split to receive daily training sessions and earn bonus Strength EXP.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            SecondaryButton(
              text: 'CHOOSE WORKOUT SPLIT',
              icon: AppIcons.training,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const WorkoutSplitsScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    final recommendedDay = activeSplit.findDayForQuest(
      splitDayId: questSplitDayId,
    );

    if (recommendedDay == null) {
      return const SizedBox.shrink();
    }

    final isRestDay = recommendedDay.isRest || recommendedDay.exercises.isEmpty;
    final previewNames = recommendedDay.exercises
        .take(3)
        .map((e) => e.name)
        .join(' • ');
    final estMins = (recommendedDay.exercises.length * 7).clamp(15, 75);

    return HudPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: completedToday
          ? AppColors.success.withValues(alpha: 0.5)
          : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                AppIcons.training,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  completedToday
                      ? 'TRAINING LOGGED TODAY'
                      : isRestDay
                          ? 'RECOVERY PROTOCOL'
                          : 'RECOMMENDED WORKOUT',
                  style: AppTypography.hudTag.copyWith(
                    color: completedToday
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: AppSpacing.roundedFull,
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  activeSplit.name,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (completedToday) ...[
            Text(
              todaySessions.first.dayLabel,
              style: AppTypography.headingMedium,
            ),
            const SizedBox(height: 2),
            Text(
              '${todaySessions.first.totalSets} sets • ${todaySessions.first.totalVolume.round()} kg volume logged today',
              style: AppTypography.bodySmall.copyWith(color: AppColors.success),
            ),
            const SizedBox(height: AppSpacing.md),
            SecondaryButton(
              text: 'VIEW WORKOUT PLAN',
              icon: AppIcons.training,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const WorkoutSplitsScreen(),
                  ),
                );
              },
            ),
          ] else if (isRestDay) ...[
            Text(
              recommendedDay.name.isNotEmpty
                  ? recommendedDay.name
                  : 'Scheduled Rest & Recovery',
              style: AppTypography.headingMedium,
            ),
            const SizedBox(height: 2),
            Text(
              'Restore stamina today with 10–15 min of mobility or a focus session.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    text: 'FOCUS SESSION',
                    icon: AppIcons.timer,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FocusToolsScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SecondaryButton(
                    text: 'ALL DAYS',
                    icon: AppIcons.calendar,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const WorkoutSplitsScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ] else ...[
            Text(
              recommendedDay.name,
              style: AppTypography.headingMedium,
            ),
            const SizedBox(height: 2),
            Text(
              '${recommendedDay.exercises.length} exercises • ~$estMins min • +STR EXP',
              style: AppTypography.bodySmall.copyWith(color: AppColors.primary),
            ),
            if (previewNames.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                previewNames,
                style: AppTypography.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            SecondaryButton(
              text: 'START WORKOUT',
              icon: AppIcons.play,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LogSessionScreen(
                      split: activeSplit,
                      day: recommendedDay,
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
