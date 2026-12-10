import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../habits/providers/habits_provider.dart';
import '../../habits/screens/habits_screen.dart';
import '../../habits/widgets/create_habit_sheet.dart';
import '../../habits/widgets/quick_habit_tile.dart';

class QuickHabitsWindow extends ConsumerStatefulWidget {
  const QuickHabitsWindow({super.key});

  @override
  ConsumerState<QuickHabitsWindow> createState() => _QuickHabitsWindowState();
}

class _QuickHabitsWindowState extends ConsumerState<QuickHabitsWindow> {
  bool _showAllHabits = false;
  bool _creatingStarterPack = false;

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(habitsNotifierProvider.select((s) => s.isLoading));
    final habits = ref.watch(habitsNotifierProvider.select((s) => s.habits));
    final todayProgress =
        ref.watch(habitsNotifierProvider.select((s) => s.todayProgress));
    final notifier = ref.read(habitsNotifierProvider.notifier);

    if (isLoading && habits.isEmpty) {
      return const HudPanel(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SkeletonLoader(width: 150, height: 16),
            SizedBox(height: AppSpacing.md),
            SkeletonLoader(height: 58),
            SizedBox(height: AppSpacing.sm),
            SkeletonLoader(height: 58),
          ],
        ),
      );
    }

    final now = DateTime.now();
    final scheduled = habits.where((h) => h.isScheduledFor(now)).toList();
    final visibleHabits =
        (_showAllHabits || scheduled.isEmpty) ? habits : scheduled;
    final completedIds = todayProgress.completedHabitIds;
    final doneCount =
        visibleHabits.where((h) => completedIds.contains(h.id)).length;
    final totalCount = visibleHabits.length;
    final allDone = totalCount > 0 && doneCount == totalCount;
    final ratio = totalCount > 0 ? (doneCount / totalCount).clamp(0.0, 1.0) : 0.0;
    final reduce = AppMotion.reduceMotion(context);

    return HudPanel(
      borderColor: allDone
          ? AppColors.success.withValues(alpha: 0.55)
          : AppColors.border,
      earnedGlowColor: allDone ? AppColors.success : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: allDone ? AppColors.success : AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'DAILY PROTOCOLS',
                  style: AppTypography.hudTag.copyWith(
                    color: allDone ? AppColors.success : AppColors.textSecondary,
                  ),
                ),
              ),
              if (totalCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: allDone
                        ? AppColors.successMuted
                        : AppColors.primaryMuted,
                    borderRadius: AppSpacing.roundedFull,
                    border: Border.all(
                      color: (allDone ? AppColors.success : AppColors.primary)
                          .withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    allDone ? 'ALL CLEARED' : '$doneCount/$totalCount DONE',
                    style: AppTypography.badge.copyWith(
                      color: allDone ? AppColors.success : AppColors.primary,
                    ),
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                icon: const Icon(
                  AppIcons.add,
                  color: AppColors.primary,
                  size: 22,
                ),
                tooltip: 'New Protocol',
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                onPressed: () =>
                    CreateHabitSheet.show(context, notifier: notifier),
              ),
            ],
          ),
          if (totalCount > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            ClipRRect(
              borderRadius: AppSpacing.roundedFull,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: ratio),
                duration: reduce ? Duration.zero : AppMotion.standard,
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 5,
                    backgroundColor: AppColors.bgMain,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      allDone ? AppColors.success : AppColors.primary,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (habits.isEmpty)
            _buildEmptyState(context, notifier)
          else ...[
            if (scheduled.isEmpty && !_showAllHabits)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  'No protocols scheduled for today. Showing all protocols.',
                  style: AppTypography.bodySmall,
                ),
              ),
            ...visibleHabits.map((habit) {
              final isDone = completedIds.contains(habit.id);
              final loggedVal = todayProgress.habitLogs[habit.id] ??
                  (isDone ? habit.targetValue : 0);
              return QuickHabitTile(
                key: ValueKey('home-habit-${habit.id}'),
                habit: habit,
                currentValue: loggedVal,
                isCompleted: isDone,
                onToggleComplete: () => notifier.toggleHabit(habit.id),
                onSetValue: (val) =>
                    notifier.setHabitProgressValue(habit.id, val),
              );
            }),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (scheduled.isNotEmpty && scheduled.length < habits.length)
                  TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _showAllHabits = !_showAllHabits);
                    },
                    child: Text(
                      _showAllHabits
                          ? 'Today Only (${scheduled.length})'
                          : 'Show All (${habits.length})',
                      style: AppTypography.labelSmall
                          .copyWith(color: AppColors.textSecondary),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const HabitsScreen()),
                    );
                  },
                  icon: Text(
                    'Manage All',
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.primary),
                  ),
                  label: const Icon(
                    AppIcons.chevronRight,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, HabitsNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primaryMuted,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
            ),
            child: const Icon(
              AppIcons.listChecks,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No Active Protocols',
            style: AppTypography.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Initialize daily habits to earn EXP, build streaks, and unlock Streak Shields.',
            style: AppTypography.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            text: 'LOAD STARTER PROTOCOLS',
            icon: AppIcons.sparkles,
            isLoading: _creatingStarterPack,
            onPressed: _creatingStarterPack
                ? null
                : () async {
                    setState(() => _creatingStarterPack = true);
                    await notifier.createStarterHabitsPack();
                    if (mounted) {
                      setState(() => _creatingStarterPack = false);
                    }
                  },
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
