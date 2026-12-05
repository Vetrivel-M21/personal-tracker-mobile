import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';

enum WeekDayStatus { done, missed, today, future }

class WeekDayEntry {
  final String label;
  final String semanticName;
  final WeekDayStatus status;
  final bool isToday;

  const WeekDayEntry({
    required this.label,
    required this.semanticName,
    required this.status,
    this.isToday = false,
  });
}

/// 7-day consistency strip showing done / missed / today / future states
/// with a weekly completion summary pill (e.g. "5/7 days").
class WeekConsistencyStrip extends StatelessWidget {
  final List<WeekDayEntry> days;
  final String title;
  final VoidCallback? onTap;

  const WeekConsistencyStrip({
    super.key,
    required this.days,
    this.title = 'WEEKLY CONSISTENCY',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final completedCount =
        days.where((d) => d.status == WeekDayStatus.done).length;
    final totalDays = days.isEmpty ? 7 : days.length;
    final isPerfectWeek = totalDays > 0 && completedCount == totalDays;

    final Color summaryColor = isPerfectWeek
        ? AppColors.gold
        : completedCount > 0
            ? AppColors.primary
            : AppColors.textMuted;

    final Color summaryBg = isPerfectWeek
        ? AppColors.warningMuted
        : completedCount > 0
            ? AppColors.primaryMuted
            : AppColors.surface2;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTypography.hudTag,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: summaryBg,
                borderRadius: AppSpacing.roundedFull,
                border: Border.all(
                  color: summaryColor.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                '$completedCount/$totalDays days',
                style: AppTypography.badge.copyWith(color: summaryColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: days.map((day) {
            return Expanded(
              child: _WeekDayNode(entry: day),
            );
          }).toList(),
        ),
      ],
    );

    if (onTap == null) return content;

    return AppPressable(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        child: content,
      ),
    );
  }
}

class _WeekDayNode extends StatelessWidget {
  final WeekDayEntry entry;

  const _WeekDayNode({required this.entry});

  @override
  Widget build(BuildContext context) {
    final Color fill;
    final Color borderColor;
    final double borderWidth;
    final Widget inner;
    final Color labelColor;
    final String statusLabel;

    switch (entry.status) {
      case WeekDayStatus.done:
        fill = AppColors.successMuted;
        borderColor = entry.isToday ? AppColors.primary : AppColors.success;
        borderWidth = entry.isToday ? 1.8 : 1.2;
        inner = const Icon(
          AppIcons.check,
          size: 16,
          color: AppColors.success,
        );
        labelColor = entry.isToday ? AppColors.primary : AppColors.textPrimary;
        statusLabel = 'completed';
      case WeekDayStatus.missed:
        fill = AppColors.surface2;
        borderColor = AppColors.border;
        borderWidth = 1.0;
        inner = const Icon(
          AppIcons.close,
          size: 13,
          color: AppColors.textMuted,
        );
        labelColor = AppColors.textMuted;
        statusLabel = 'missed';
      case WeekDayStatus.today:
        fill = AppColors.primaryMuted;
        borderColor = AppColors.primary;
        borderWidth = 1.6;
        inner = Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
        );
        labelColor = AppColors.primary;
        statusLabel = 'today, pending';
      case WeekDayStatus.future:
        fill = AppColors.bgMain;
        borderColor = AppColors.borderSubtle;
        borderWidth = 1.0;
        inner = Container(
          width: 4,
          height: 4,
          decoration: const BoxDecoration(
            color: AppColors.borderStrong,
            shape: BoxShape.circle,
          ),
        );
        labelColor = AppColors.textMuted.withValues(alpha: 0.65);
        statusLabel = 'upcoming';
    }

    return Semantics(
      label: '${entry.semanticName}: $statusLabel',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSpacing.weekDotSize,
            height: AppSpacing.weekDotSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            alignment: Alignment.center,
            child: inner,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            entry.label,
            style: AppTypography.labelSmall.copyWith(
              color: labelColor,
              fontWeight: entry.isToday ? FontWeight.w700 : FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.clip,
          ),
        ],
      ),
    );
  }
}

