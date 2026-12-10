import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../notifications/services/notification_engine.dart';
import '../models/habit.dart';

/// Fast, one-tap System habit row supporting Yes/No, Numeric, and Timer habits,
/// individual streaks, stat affinity, and XP reward tags.
class QuickHabitTile extends StatefulWidget {
  final Habit habit;
  final int currentValue;
  final bool isCompleted;
  final VoidCallback onToggleComplete;
  final ValueChanged<int>? onSetValue;
  final VoidCallback? onEdit;
  final VoidCallback? onArchive;
  final bool showOptionsMenu;

  const QuickHabitTile({
    super.key,
    required this.habit,
    required this.currentValue,
    required this.isCompleted,
    required this.onToggleComplete,
    this.onSetValue,
    this.onEdit,
    this.onArchive,
    this.showOptionsMenu = false,
  });

  @override
  State<QuickHabitTile> createState() => _QuickHabitTileState();
}

class _QuickHabitTileState extends State<QuickHabitTile> {
  Timer? _timer;
  bool _isRunning = false;
  late int _elapsedSeconds;

  @override
  void initState() {
    super.initState();
    _elapsedSeconds = widget.currentValue;
  }

  @override
  void didUpdateWidget(covariant QuickHabitTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isRunning && oldWidget.currentValue != widget.currentValue) {
      _elapsedSeconds = widget.currentValue;
    }
    if (widget.isCompleted && _isRunning) {
      _stopTimer(persist: false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_isRunning) {
      NotificationEngine.instance.cancelNotification(
        NotificationEngine.idHabitTimer,
      );
    }
    super.dispose();
  }

  void _toggleTimer() {
    if (_isRunning) {
      _stopTimer(persist: true);
    } else {
      HapticFeedback.mediumImpact();
      setState(() => _isRunning = true);
      final remaining = widget.habit.targetValue - _elapsedSeconds;
      if (remaining > 0) {
        NotificationEngine.instance.scheduleTimerAlert(
          id: NotificationEngine.idHabitTimer,
          delay: Duration(seconds: remaining),
          title: 'PROTOCOL TIMER COMPLETE',
          body: '${widget.habit.name} target reached.',
          route: 'habits',
        );
      }
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _elapsedSeconds++;
        });
        if (_elapsedSeconds >= widget.habit.targetValue) {
          _stopTimer(persist: true);
        }
      });
    }
  }

  void _stopTimer({required bool persist}) {
    _timer?.cancel();
    _timer = null;
    NotificationEngine.instance.cancelNotification(
      NotificationEngine.idHabitTimer,
    );
    if (mounted) {
      setState(() => _isRunning = false);
    }
    if (persist) {
      HapticFeedback.lightImpact();
      widget.onSetValue?.call(_elapsedSeconds);
    }
  }

  Color _parseColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  Color _statColor(String stat) {
    switch (stat.toUpperCase()) {
      case 'STR':
        return AppColors.danger;
      case 'AGI':
        return AppColors.primary;
      case 'END':
        return AppColors.gold;
      default:
        return AppColors.success;
    }
  }

  String _formatDuration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final m = (safe ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.habit;
    final done = widget.isCompleted;
    final accent = _parseColor(h.color);
    final statColor = _statColor(h.statType);
    final reduce = AppMotion.reduceMotion(context);
    final effectiveValue = h.isTimer && _isRunning
        ? _elapsedSeconds
        : widget.currentValue;
    final progress = h.targetValue > 0
        ? (effectiveValue / h.targetValue).clamp(0.0, 1.0)
        : (done ? 1.0 : 0.0);

    return AnimatedContainer(
      duration: reduce ? Duration.zero : AppMotion.fast,
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: done ? AppColors.surface2 : AppColors.surface1,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(
          color: done
              ? AppColors.success.withValues(alpha: 0.45)
              : _isRunning
                  ? AppColors.primary.withValues(alpha: 0.65)
                  : AppColors.border,
          width: (done || _isRunning) ? 1.4 : 1.0,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppSpacing.roundedMd,
          onTap: h.isBoolean
              ? () {
                  HapticFeedback.mediumImpact();
                  widget.onToggleComplete();
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    // 48dp minimum 1-tap completion node
                    Semantics(
                      button: true,
                      label: '${h.name}, ${done ? 'completed' : 'incomplete'}',
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          widget.onToggleComplete();
                        },
                        borderRadius: AppSpacing.roundedSm,
                        child: SizedBox(
                          width: AppSpacing.minTouchTarget,
                          height: AppSpacing.minTouchTarget,
                          child: Center(
                            child: AnimatedContainer(
                              duration: reduce ? Duration.zero : AppMotion.fast,
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: done ? AppColors.success : Colors.transparent,
                                borderRadius: AppSpacing.roundedSm,
                                border: Border.all(
                                  color: done ? AppColors.success : accent,
                                  width: 2,
                                ),
                                boxShadow: done
                                    ? [AppColors.earnedGlow(AppColors.success)]
                                    : null,
                              ),
                              child: done
                                  ? const Icon(
                                      AppIcons.check,
                                      size: 18,
                                      color: AppColors.bgMain,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            h.name,
                            style: AppTypography.bodyMedium.copyWith(
                              color: done
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              decoration:
                                  done ? TextDecoration.lineThrough : null,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _MicroTag(
                                text: h.statType,
                                color: statColor,
                              ),
                              _MicroTag(
                                text: '+${h.xpReward} XP',
                                color: AppColors.primary,
                              ),
                              if (h.currentStreak > 0)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      AppIcons.flame,
                                      size: 12,
                                      color: h.currentStreak >= 7
                                          ? AppColors.gold
                                          : AppColors.orange,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${h.currentStreak}d',
                                      style: AppTypography.labelSmall.copyWith(
                                        color: h.currentStreak >= 7
                                            ? AppColors.gold
                                            : AppColors.orange,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (h.isNumeric) _buildNumericControls(effectiveValue),
                    if (h.isTimer) _buildTimerControls(effectiveValue),
                    if (widget.showOptionsMenu)
                      IconButton(
                        icon: const Icon(
                          Icons.more_vert_rounded,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                        tooltip: 'Habit options',
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.minTouchTarget,
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        onPressed: () => _showOptions(context),
                      ),
                  ],
                ),
                if (!h.isBoolean) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.minTouchTarget + AppSpacing.xs,
                      right: AppSpacing.sm,
                    ),
                    child: ClipRRect(
                      borderRadius: AppSpacing.roundedFull,
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: AppColors.bgMain,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          done ? AppColors.success : accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumericControls(int value) {
    final unitSuffix = widget.habit.unit.isNotEmpty ? ' ${widget.habit.unit}' : '';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SquareStepButton(
          icon: Icons.remove_rounded,
          semanticLabel: 'Decrease ${widget.habit.name}',
          onTap: value > 0
              ? () {
                  HapticFeedback.selectionClick();
                  widget.onSetValue?.call((value - 1).clamp(0, 100000));
                }
              : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(
            '$value/${widget.habit.targetValue}$unitSuffix',
            style: AppTypography.badge.copyWith(
              color: widget.isCompleted
                  ? AppColors.success
                  : AppColors.textPrimary,
            ),
          ),
        ),
        _SquareStepButton(
          icon: Icons.add_rounded,
          semanticLabel: 'Increase ${widget.habit.name}',
          accent: true,
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onSetValue?.call(value + 1);
          },
        ),
      ],
    );
  }

  Widget _buildTimerControls(int seconds) {
    final remaining = (widget.habit.targetValue - seconds).clamp(0, 86400);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _formatDuration(remaining),
          style: AppTypography.monoTimer.copyWith(
            fontSize: 13,
            color: _isRunning
                ? AppColors.primary
                : widget.isCompleted
                    ? AppColors.success
                    : AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        _SquareStepButton(
          icon: _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
          semanticLabel: _isRunning
              ? 'Pause ${widget.habit.name}'
              : 'Start ${widget.habit.name}',
          accent: true,
          onTap: widget.isCompleted ? null : _toggleTimer,
        ),
      ],
    );
  }

  void _showOptions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface3,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusXl)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.onEdit != null)
              ListTile(
                leading: const Icon(AppIcons.edit, color: AppColors.primary),
                title: Text('Edit Protocol', style: AppTypography.bodyMedium),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onEdit?.call();
                },
              ),
            if (widget.onArchive != null)
              ListTile(
                leading: const Icon(
                  Icons.archive_outlined,
                  color: AppColors.warning,
                ),
                title: Text('Archive Protocol', style: AppTypography.bodyMedium),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onArchive?.call();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _MicroTag extends StatelessWidget {
  final String text;
  final Color color;

  const _MicroTag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: AppSpacing.roundedSm,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: AppTypography.hudTag.copyWith(
          color: color,
          fontSize: 9,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _SquareStepButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool accent;

  const _SquareStepButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.roundedSm,
        child: Container(
          width: AppSpacing.minTouchTarget,
          height: AppSpacing.minTouchTarget,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent ? AppColors.primaryMuted : AppColors.surface2,
            borderRadius: AppSpacing.roundedSm,
            border: Border.all(
              color: onTap == null
                  ? AppColors.borderSubtle
                  : accent
                      ? AppColors.primary.withValues(alpha: 0.45)
                      : AppColors.border,
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color: onTap == null
                ? AppColors.textMuted
                : accent
                    ? AppColors.primary
                    : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
