import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/hud_panel.dart';
import '../models/daily_progress.dart';
import '../providers/habits_provider.dart';

class DailyHistorySheet extends ConsumerStatefulWidget {
  const DailyHistorySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface3,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusXl)),
      ),
      builder: (_) => const DailyHistorySheet(),
    );
  }

  @override
  ConsumerState<DailyHistorySheet> createState() => _DailyHistorySheetState();
}

class _DailyHistorySheetState extends ConsumerState<DailyHistorySheet> {
  late DateTime _visibleMonth;
  late String _selectedDateKey;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
    _selectedDateKey = HabitsState.formatHabitDate(now);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(habitsNotifierProvider.notifier).loadMonthHistory(_visibleMonth);
    });
  }

  void _changeMonth(int delta) {
    HapticFeedback.selectionClick();
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    setState(() => _visibleMonth = next);
    ref.read(habitsNotifierProvider.notifier).loadMonthHistory(next);
  }

  @override
  Widget build(BuildContext context) {
    final habitsState = ref.watch(habitsNotifierProvider);
    final totalHabits = habitsState.habits.length;
    final history = habitsState.historyByDate;
    final selectedEntry = history[_selectedDateKey];

    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final leadingEmpty = _visibleMonth.weekday - 1; // 1=Mon -> 0 leading
    final todayStr = HabitsState.formatHabitDate(DateTime.now());

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: AppSpacing.dragHandleWidth,
                height: AppSpacing.dragHandleHeight,
                decoration: const BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: AppSpacing.roundedFull,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SYSTEM LOG ARCHIVE', style: AppTypography.hudTag),
                    const SizedBox(height: 2),
                    Text(
                      '${months[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                      style: AppTypography.headingMedium,
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: () => _changeMonth(-1),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: () => _changeMonth(1),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                  .map(
                    (d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: AppTypography.hudTag
                              .copyWith(color: AppColors.textMuted),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.xs),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
              ),
              itemCount: leadingEmpty + daysInMonth,
              itemBuilder: (context, idx) {
                if (idx < leadingEmpty) return const SizedBox.shrink();
                final dayNum = idx - leadingEmpty + 1;
                final date = DateTime(
                  _visibleMonth.year,
                  _visibleMonth.month,
                  dayNum,
                );
                final key = HabitsState.formatHabitDate(date);
                final entry = history[key];
                final doneCount = entry?.completedHabitIds.length ?? 0;
                final ratio = totalHabits > 0
                    ? (doneCount / totalHabits).clamp(0.0, 1.0)
                    : (doneCount > 0 ? 1.0 : 0.0);
                final isSelected = key == _selectedDateKey;
                final isToday = key == todayStr;

                Color fill = AppColors.surface2;
                if (ratio >= 1.0 && doneCount > 0) {
                  fill = AppColors.success.withValues(alpha: 0.35);
                } else if (doneCount > 0) {
                  fill = AppColors.primary.withValues(alpha: 0.25);
                }

                return InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedDateKey = key);
                  },
                  borderRadius: AppSpacing.roundedSm,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: AppSpacing.roundedSm,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : isToday
                                ? AppColors.primary.withValues(alpha: 0.45)
                                : AppColors.border,
                        width: isSelected ? 1.8 : 1.0,
                      ),
                    ),
                    child: Text(
                      '$dayNum',
                      style: AppTypography.labelSmall.copyWith(
                        color: doneCount > 0
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                        fontWeight:
                            isToday ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSelectedDayCard(selectedEntry, totalHabits),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedDayCard(DailyProgress? entry, int totalHabits) {
    if (entry == null) {
      return HudPanel(
        backgroundColor: AppColors.surface2,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            const Icon(AppIcons.calendar, size: 18, color: AppColors.textMuted),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                '$_selectedDateKey — No activity logged on this date.',
                style: AppTypography.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    return HudPanel(
      backgroundColor: AppColors.surface2,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_selectedDateKey, style: AppTypography.headingSmall),
              Text(
                '${entry.completedHabitIds.length}/$totalHabits Protocols',
                style: AppTypography.badge.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              _DetailPill(label: 'Mood: ${entry.mood}', color: AppColors.primary),
              if (entry.energy != null)
                _DetailPill(
                  label: 'Energy: ${entry.energy}/5',
                  color: AppColors.gold,
                ),
              if (entry.sleepQuality != null)
                _DetailPill(
                  label: 'Sleep: ${entry.sleepQuality}/5',
                  color: AppColors.rankViolet,
                ),
              if (entry.weightKg != null)
                _DetailPill(
                  label: '${entry.weightKg!.toStringAsFixed(1)} kg',
                  color: AppColors.success,
                ),
              if (entry.learningHours > 0)
                _DetailPill(
                  label: 'Focus: ${entry.learningHours.toStringAsFixed(1)}h',
                  color: AppColors.cyanLight,
                ),
            ],
          ),
          if (entry.notes.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              entry.notes,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailPill extends StatelessWidget {
  final String label;
  final Color color;

  const _DetailPill({required this.label, required this.color});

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
