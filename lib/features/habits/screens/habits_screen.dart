import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../../home/widgets/daily_status_summary_card.dart';
import '../providers/habits_provider.dart';
import '../widgets/create_habit_sheet.dart';
import '../widgets/daily_history_sheet.dart';
import '../widgets/quick_habit_tile.dart';
import '../widgets/streak_shield_badge.dart';

class HabitsScreen extends ConsumerWidget {
  final bool isEmbedded;

  const HabitsScreen({super.key, this.isEmbedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(habitsNotifierProvider);
    final notifier = ref.read(habitsNotifierProvider.notifier);

    final content = state.isLoading && state.habits.isEmpty
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          )
        : RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => notifier.loadTodayData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StreakShieldBadge(stats: state.streakStats),
                  const SizedBox(height: AppSpacing.md),
                  const DailyStatusSummaryCard(),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('DAILY PROTOCOLS', style: AppTypography.hudTag),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${state.todayProgress.completedHabitIds.length} / ${state.habits.length} Done',
                            style: AppTypography.labelSmall
                                .copyWith(color: AppColors.primary),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          IconButton(
                            icon: const Icon(
                              AppIcons.calendar,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                            tooltip: 'History Calendar',
                            constraints: const BoxConstraints(
                              minWidth: AppSpacing.minTouchTarget,
                              minHeight: AppSpacing.minTouchTarget,
                            ),
                            onPressed: () => DailyHistorySheet.show(context),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.add_circle_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                            tooltip: 'Add Protocol',
                            constraints: const BoxConstraints(
                              minWidth: AppSpacing.minTouchTarget,
                              minHeight: AppSpacing.minTouchTarget,
                            ),
                            onPressed: () => CreateHabitSheet.show(
                              context,
                              notifier: notifier,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (state.habits.isEmpty)
                    _buildEmptyHabits(context, notifier)
                  else
                    ...state.habits.map((habit) {
                      final isCompleted =
                          state.isHabitCompletedToday(habit.id);
                      final val = state.valueForHabit(habit.id);
                      return QuickHabitTile(
                        key: ValueKey('habits-screen-${habit.id}'),
                        habit: habit,
                        currentValue: val,
                        isCompleted: isCompleted,
                        showOptionsMenu: true,
                        onToggleComplete: () => notifier.toggleHabit(habit.id),
                        onSetValue: (nextVal) =>
                            notifier.setHabitProgressValue(habit.id, nextVal),
                        onEdit: () => CreateHabitSheet.show(
                          context,
                          notifier: notifier,
                          existing: habit,
                        ),
                        onArchive: () => notifier.archiveHabit(habit.id),
                      );
                    }),
                  const SizedBox(height: AppSpacing.bottomNavClearance),
                ],
              ),
            ),
          );

    if (isEmbedded) {
      return content;
    }

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text('Daily Protocols', style: AppTypography.headingMedium),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.calendar, color: AppColors.textSecondary),
            tooltip: 'Calendar History',
            onPressed: () => DailyHistorySheet.show(context),
          ),
          IconButton(
            icon: const Icon(AppIcons.add, color: AppColors.primary),
            tooltip: 'New Protocol',
            onPressed: () => CreateHabitSheet.show(
              context,
              notifier: notifier,
            ),
          ),
        ],
      ),
      body: content,
    );
  }

  Widget _buildEmptyHabits(BuildContext context, HabitsNotifier notifier) {
    return HudPanel(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          const Icon(
            AppIcons.listChecks,
            color: AppColors.primary,
            size: 44,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('No protocols created yet', style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Form daily Yes/No, numeric, or timed rituals to earn EXP and build streaks.',
            style: AppTypography.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            text: 'LOAD STARTER PROTOCOLS',
            icon: AppIcons.sparkles,
            onPressed: () => notifier.createStarterHabitsPack(),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            text: 'CREATE CUSTOM PROTOCOL',
            icon: AppIcons.add,
            onPressed: () =>
                CreateHabitSheet.show(context, notifier: notifier),
          ),
        ],
      ),
    );
  }
}
