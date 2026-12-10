import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../models/habit.dart';
import '../providers/habits_provider.dart';

class CreateHabitSheet extends StatefulWidget {
  final HabitsNotifier notifier;
  final Habit? existing;

  const CreateHabitSheet({
    super.key,
    required this.notifier,
    this.existing,
  });

  static Future<void> show(
    BuildContext context, {
    required HabitsNotifier notifier,
    Habit? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface3,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusXl)),
      ),
      builder: (_) => CreateHabitSheet(notifier: notifier, existing: existing),
    );
  }

  @override
  State<CreateHabitSheet> createState() => _CreateHabitSheetState();
}

class _CreateHabitSheetState extends State<CreateHabitSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _targetController;
  late final TextEditingController _unitController;
  late String _habitType;
  late String _statType;
  late int _xpReward;
  late int _scheduleMask;
  late String _colorHex;
  bool _saving = false;

  static const _colors = [
    '#22D3EE',
    '#A855F7',
    '#10B981',
    '#F59E0B',
    '#F97316',
    '#EF4444',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _habitType = e?.habitType ?? 'boolean';
    final initialTarget = e == null
        ? (_habitType == 'timer' ? 15 : 1)
        : (e.isTimer ? (e.targetValue / 60).ceil() : e.targetValue);
    _targetController = TextEditingController(text: '$initialTarget');
    _unitController = TextEditingController(
      text: e?.unit ?? (_habitType == 'timer' ? 'min' : ''),
    );
    _statType = e?.statType ?? 'VIT';
    _xpReward = e?.xpReward ?? 10;
    _scheduleMask = e?.schedule ?? 127;
    _colorHex = e?.color ?? '#22D3EE';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _toggleDay(int isoDay) {
    HapticFeedback.selectionClick();
    final bit = 1 << (isoDay - 1);
    final next = _scheduleMask ^ bit;
    // Prevent disabling all 7 days
    if (next == 0) return;
    setState(() => _scheduleMask = next);
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    int parsedTarget = int.tryParse(_targetController.text.trim()) ?? 1;
    if (parsedTarget < 1) parsedTarget = 1;
    final storedTarget =
        _habitType == 'timer' ? parsedTarget * 60 : (_habitType == 'boolean' ? 1 : parsedTarget);
    final unit = _habitType == 'boolean'
        ? ''
        : (_habitType == 'timer' && _unitController.text.trim().isEmpty
            ? 'min'
            : _unitController.text.trim());

    setState(() => _saving = true);
    HapticFeedback.mediumImpact();

    final bool ok;
    if (widget.existing != null) {
      ok = await widget.notifier.updateHabit(
        widget.existing!.id,
        name: name,
        color: _colorHex,
        schedule: _scheduleMask,
        habitType: _habitType,
        targetValue: storedTarget,
        unit: unit,
        xpReward: _xpReward,
        statType: _statType,
      );
    } else {
      ok = await widget.notifier.createHabit(
        name,
        color: _colorHex,
        schedule: _scheduleMask,
        habitType: _habitType,
        targetValue: storedTarget,
        unit: unit,
        xpReward: _xpReward,
        statType: _statType,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save protocol. Check name uniqueness.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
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
            Text(
              widget.existing != null
                  ? 'CONFIGURE PROTOCOL'
                  : 'NEW DAILY PROTOCOL',
              style: AppTypography.headingMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _nameController,
              autofocus: widget.existing == null,
              maxLength: 50,
              style: AppTypography.bodyLarge,
              decoration: const InputDecoration(
                labelText: 'Protocol Name',
                hintText: 'e.g., Cold Shower, Hydrate 3L, Read 20m',
                counterText: '',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('TRACKING MODE', style: AppTypography.hudTag),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                _ModeChip(
                  label: 'Yes / No',
                  selected: _habitType == 'boolean',
                  onTap: () => setState(() => _habitType = 'boolean'),
                ),
                const SizedBox(width: AppSpacing.xs),
                _ModeChip(
                  label: 'Numeric',
                  selected: _habitType == 'numeric',
                  onTap: () {
                    setState(() {
                      _habitType = 'numeric';
                      if ((int.tryParse(_targetController.text) ?? 1) <= 1) {
                        _targetController.text = '3';
                      }
                    });
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
                _ModeChip(
                  label: 'Timer',
                  selected: _habitType == 'timer',
                  onTap: () {
                    setState(() {
                      _habitType = 'timer';
                      if ((int.tryParse(_targetController.text) ?? 1) <= 1) {
                        _targetController.text = '15';
                      }
                      if (_unitController.text.isEmpty) {
                        _unitController.text = 'min';
                      }
                    });
                  },
                ),
              ],
            ),
            if (_habitType != 'boolean') ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _targetController,
                      keyboardType: TextInputType.number,
                      style: AppTypography.bodyLarge,
                      decoration: InputDecoration(
                        labelText: _habitType == 'timer'
                            ? 'Duration (minutes)'
                            : 'Daily Target',
                      ),
                    ),
                  ),
                  if (_habitType == 'numeric') ...[
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: _unitController,
                        maxLength: 24,
                        style: AppTypography.bodyLarge,
                        decoration: const InputDecoration(
                          labelText: 'Unit (optional)',
                          hintText: 'L, glasses, pages',
                          counterText: '',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text('STAT AFFINITY & EXP', style: AppTypography.hudTag),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: ['STR', 'AGI', 'VIT', 'END'].map((st) {
                final selected = _statType == st;
                return ChoiceChip(
                  label: Text(st),
                  selected: selected,
                  onSelected: (_) => setState(() => _statType = st),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: [10, 15, 20, 25].map((xp) {
                final selected = _xpReward == xp;
                return ChoiceChip(
                  label: Text('+$xp XP'),
                  selected: selected,
                  onSelected: (_) => setState(() => _xpReward = xp),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('WEEKLY SCHEDULE', style: AppTypography.hudTag),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (idx) {
                final iso = idx + 1;
                final active = (_scheduleMask & (1 << idx)) != 0;
                return InkWell(
                  onTap: () => _toggleDay(iso),
                  borderRadius: AppSpacing.roundedFull,
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primaryMuted : AppColors.surface2,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: active ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Text(
                      dayLabels[idx],
                      style: AppTypography.badge.copyWith(
                        color: active
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: _colors.map((hex) {
                final color = Color(int.parse('FF${hex.substring(1)}', radix: 16));
                final selected = _colorHex.toUpperCase() == hex;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: InkWell(
                    onTap: () => setState(() => _colorHex = hex),
                    borderRadius: AppSpacing.roundedFull,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? AppColors.white
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              text: widget.existing != null ? 'SAVE PROTOCOL' : 'ADD PROTOCOL',
              isLoading: _saving,
              onPressed: _saving ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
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
        borderRadius: AppSpacing.roundedMd,
        child: Container(
          constraints:
              const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryMuted : AppColors.surface2,
            borderRadius: AppSpacing.roundedMd,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: selected ? AppColors.primary : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
