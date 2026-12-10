import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../models/daily_progress.dart';
import '../providers/habits_provider.dart';

class DailyCheckInSheet extends StatefulWidget {
  final DailyProgress initialProgress;
  final HabitsNotifier notifier;

  const DailyCheckInSheet({
    super.key,
    required this.initialProgress,
    required this.notifier,
  });

  static Future<void> show(
    BuildContext context, {
    required DailyProgress initialProgress,
    required HabitsNotifier notifier,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface3,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusXl)),
      ),
      builder: (_) => DailyCheckInSheet(
        initialProgress: initialProgress,
        notifier: notifier,
      ),
    );
  }

  @override
  State<DailyCheckInSheet> createState() => _DailyCheckInSheetState();
}

class _DailyCheckInSheetState extends State<DailyCheckInSheet> {
  late String _mood;
  int? _energy;
  int? _sleepQuality;
  late double _learningHours;
  late final TextEditingController _weightController;
  late final TextEditingController _notesController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProgress;
    _mood = p.mood.isEmpty ? 'Good' : p.mood;
    _energy = p.energy;
    _sleepQuality = p.sleepQuality;
    _learningHours = p.learningHours;
    _weightController = TextEditingController(
      text: p.weightKg != null ? p.weightKg!.toStringAsFixed(1) : '',
    );
    _notesController = TextEditingController(text: p.notes);
  }

  @override
  void dispose() {
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    HapticFeedback.mediumImpact();
    setState(() => _saving = true);

    final weightText = _weightController.text.trim();
    final parsedWeight = weightText.isEmpty ? null : double.tryParse(weightText);

    final ok = await widget.notifier.saveDailyCheckIn(
      mood: _mood,
      energy: _energy,
      sleepQuality: _sleepQuality,
      weightKg: parsedWeight,
      learningHours: _learningHours,
      notes: _notesController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save daily log. Please retry.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.md,
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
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
            Text('SYSTEM DAILY LOG', style: AppTypography.headingMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Track condition, energy, recovery, and mindset notes.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),

            Text('MOOD', style: AppTypography.hudTag),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: ['Great', 'Good', 'Average', 'Bad'].map((m) {
                final selected = _mood == m;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _mood = m);
                      },
                      borderRadius: AppSpacing.roundedSm,
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primaryMuted
                              : AppColors.surface2,
                          borderRadius: AppSpacing.roundedSm,
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          m == 'Average' ? 'Avg' : m,
                          style: AppTypography.labelSmall.copyWith(
                            color: selected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),

            Text('ENERGY LEVEL (1–5)', style: AppTypography.hudTag),
            const SizedBox(height: AppSpacing.xs),
            _RatingRow(
              selected: _energy,
              accent: AppColors.primary,
              onSelect: (v) => setState(() => _energy = v),
            ),
            const SizedBox(height: AppSpacing.md),

            Text('SLEEP QUALITY (1–5)', style: AppTypography.hudTag),
            const SizedBox(height: AppSpacing.xs),
            _RatingRow(
              selected: _sleepQuality,
              accent: AppColors.rankViolet,
              onSelect: (v) => setState(() => _sleepQuality = v),
            ),
            const SizedBox(height: AppSpacing.md),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _weightController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: AppTypography.bodyLarge,
                    decoration: const InputDecoration(
                      labelText: 'Weight (kg, optional)',
                      hintText: 'e.g., 72.5',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: AppSpacing.roundedMd,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('STUDY / FOCUS', style: AppTypography.hudTag),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_rounded, size: 18),
                              onPressed: _learningHours >= 0.5
                                  ? () => setState(() => _learningHours -= 0.5)
                                  : null,
                            ),
                            Text(
                              '${_learningHours.toStringAsFixed(1)}h',
                              style: AppTypography.monoTimer.copyWith(
                                fontSize: 15,
                                color: AppColors.primary,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              onPressed: () =>
                                  setState(() => _learningHours += 0.5),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            TextField(
              controller: _notesController,
              maxLines: 3,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              decoration: const InputDecoration(
                labelText: 'Journal / System Notes',
                hintText: 'Record daily wins, energy patterns, or reflections...',
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              text: 'SYNC DAILY LOG',
              isLoading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  final int? selected;
  final Color accent;
  final ValueChanged<int> onSelect;

  const _RatingRow({
    required this.selected,
    required this.accent,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (i) {
        final value = i + 1;
        final isSel = selected == value;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 4 ? AppSpacing.xs : 0),
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onSelect(value);
              },
              borderRadius: AppSpacing.roundedSm,
              child: Container(
                constraints:
                    const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSel
                      ? accent.withValues(alpha: 0.16)
                      : AppColors.surface2,
                  borderRadius: AppSpacing.roundedSm,
                  border: Border.all(
                    color: isSel ? accent : AppColors.border,
                  ),
                ),
                child: Text(
                  '$value',
                  style: AppTypography.badge.copyWith(
                    color: isSel ? accent : AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
