import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../../notifications/services/notification_engine.dart';
import '../../system/providers/hunter_provider.dart';
import '../../system/providers/xp_feedback_provider.dart';
import '../models/workout_session.dart';
import '../models/workout_split.dart';
import '../providers/workouts_provider.dart';

class LogSessionScreen extends ConsumerStatefulWidget {
  final WorkoutSplitDetail split;
  final WorkoutSplitDay day;

  const LogSessionScreen({
    super.key,
    required this.split,
    required this.day,
  });

  @override
  ConsumerState<LogSessionScreen> createState() => _LogSessionScreenState();
}

class _SetEntry {
  final String? exerciseId;
  final String exerciseName;
  final int setNumber;
  final TextEditingController repsController;
  final TextEditingController weightController;
  final TextEditingController durationController;
  final bool isTimed;
  double rpe;
  String setType;
  bool isCompleted;

  _SetEntry({
    this.exerciseId,
    required this.exerciseName,
    required this.setNumber,
    required String defaultReps,
    required String defaultWeight,
    this.isTimed = false,
    this.rpe = 8.0,
    this.setType = 'normal',
  })  : repsController = TextEditingController(text: defaultReps),
        weightController = TextEditingController(text: defaultWeight),
        durationController = TextEditingController(text: isTimed ? '30' : ''),
        isCompleted = false;

  void dispose() {
    repsController.dispose();
    weightController.dispose();
    durationController.dispose();
  }
}

class _LogSessionScreenState extends ConsumerState<LogSessionScreen> {
  final Map<String, List<_SetEntry>> _exerciseSets = {};
  final TextEditingController _notesController = TextEditingController();
  bool _isSaving = false;

  Timer? _restTimer;
  int _restSecondsRemaining = 0;
  int _totalRestSeconds = 60;
  bool _showRestBanner = false;

  @override
  void initState() {
    super.initState();
    _initExerciseSets();
  }

  void _initExerciseSets() {
    for (final ex in widget.day.exercises) {
      final sets = <_SetEntry>[];
      final isTimed = ex.targetReps.toLowerCase().contains('s') || ex.name.toLowerCase().contains('plank') || ex.name.toLowerCase().contains('hold');
      for (int i = 1; i <= ex.targetSets; i++) {
        final parsedReps = _extractReps(ex.targetReps);
        sets.add(_SetEntry(
          exerciseId: ex.exerciseId,
          exerciseName: ex.name,
          setNumber: i,
          defaultReps: parsedReps.toString(),
          defaultWeight: '', // Nullable, never default to 0
          isTimed: isTimed,
          rpe: 8.0,
          setType: 'normal',
        ));
      }
      _exerciseSets[ex.name] = sets;
    }
  }

  int _extractReps(String targetReps) {
    final firstNum = RegExp(r'\d+').firstMatch(targetReps);
    if (firstNum != null) {
      return int.tryParse(firstNum.group(0)!) ?? 10;
    }
    return 10;
  }

  void _triggerRestTimer(String exerciseName) {
    HapticFeedback.mediumImpact();
    _restTimer?.cancel();
    final lower = exerciseName.toLowerCase();
    final isCompound = lower.contains('bench') ||
        lower.contains('squat') ||
        lower.contains('deadlift') ||
        lower.contains('overhead') ||
        lower.contains('press');
    _totalRestSeconds = isCompound ? 90 : 60;
    _restSecondsRemaining = _totalRestSeconds;
    _showRestBanner = true;
    NotificationEngine.instance.scheduleTimerAlert(
      id: NotificationEngine.idWorkoutRestTimer,
      delay: Duration(seconds: _totalRestSeconds),
      title: 'REST COMPLETE',
      body: 'Ready for your next set of $exerciseName.',
      route: 'workout',
    );

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_restSecondsRemaining > 1) {
          _restSecondsRemaining--;
        } else {
          _restSecondsRemaining = 0;
          _showRestBanner = false;
          HapticFeedback.heavyImpact();
          timer.cancel();
        }
      });
    });
  }

  void _skipRestTimer() {
    _restTimer?.cancel();
    NotificationEngine.instance.cancelNotification(
      NotificationEngine.idWorkoutRestTimer,
    );
    setState(() {
      _restSecondsRemaining = 0;
      _showRestBanner = false;
    });
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    NotificationEngine.instance.cancelNotification(
      NotificationEngine.idWorkoutRestTimer,
    );
    for (final sets in _exerciseSets.values) {
      for (final s in sets) {
        s.dispose();
      }
    }
    _notesController.dispose();
    super.dispose();
  }

  int get _totalSetsCount =>
      _exerciseSets.values.fold(0, (sum, list) => sum + list.length);

  int get _completedSetsCount => _exerciseSets.values
      .fold(0, (sum, list) => sum + list.where((s) => s.isCompleted).length);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.bgMain,
        appBar: AppBar(
          title: Text(widget.day.name, style: AppTypography.headingMedium),
        ),
        body: Column(
          children: [
            if (_showRestBanner) _buildRestCountdownBanner(),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSessionMetaCard(),
                    const SizedBox(height: AppSpacing.lg),
                    ...widget.day.exercises.map((ex) => _buildExerciseSetTable(ex)),
                    const SizedBox(height: AppSpacing.lg),
                    _buildNotesInput(),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildStickyBottomBar(),
      ),
    );
  }

  Widget _buildRestCountdownBanner() {
    final progress = _totalRestSeconds > 0
        ? _restSecondsRemaining / _totalRestSeconds
        : 0.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bgCardSolid,
        border: const Border(bottom: BorderSide(color: AppColors.primary, width: 2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 3,
                  color: AppColors.primary,
                  backgroundColor: AppColors.border,
                ),
                Center(
                  child: Text(
                    '$_restSecondsRemaining',
                    style: AppTypography.labelSmall.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'REST TIMER ACTIVE',
                  style: AppTypography.labelSmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Catch your breath for the next set',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _skipRestTimer,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textMuted,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('SKIP'),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionMetaCard() {
    final today = DateTime.now();
    final dateStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    return HudPanel(
      useHeroGradient: true,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ACTIVE TRAINING SESSION', style: AppTypography.hudTag),
                const SizedBox(height: 4),
                Text(
                  '${widget.split.name} • ${widget.day.name}',
                  style: AppTypography.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.bgMain,
              borderRadius: AppSpacing.roundedSm,
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              dateStr,
              style: AppTypography.badge.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseSetTable(WorkoutSplitExercise ex) {
    final sets = _exerciseSets[ex.name] ?? [];
    final isTimed = sets.isNotEmpty && sets.first.isTimed;
    final completedSets = sets.where((s) => s.isCompleted).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: HudPanel(
        padding: const EdgeInsets.all(AppSpacing.md),
        borderColor: completedSets == sets.length && sets.isNotEmpty
            ? AppColors.success.withValues(alpha: 0.45)
            : AppColors.border,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(ex.name, style: AppTypography.titleMedium),
                ),
                if (isTimed)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: AppSpacing.roundedSm,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text('TIMED', style: AppTypography.hudTag),
                  )
                else
                  Text(
                    '$completedSets/${sets.length} SETS',
                    style: AppTypography.hudTag.copyWith(
                      color: completedSets == sets.length && sets.isNotEmpty
                          ? AppColors.success
                          : AppColors.textMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ...sets.map((s) => _buildSetRow(s)),
          ],
        ),
      ),
    );
  }

  String _setTypeLabel(String type) {
    switch (type) {
      case 'warmup':
        return 'WARMUP';
      case 'drop':
        return 'DROP';
      case 'failure':
        return 'FAILURE';
      default:
        return 'NORMAL';
    }
  }

  Future<void> _showSetTypePicker(_SetEntry s) async {
    HapticFeedback.selectionClick();
    final options = [
      ('normal', 'Normal', 'Standard working set'),
      ('warmup', 'Warmup', 'Lighter ramp-up set'),
      ('drop', 'Drop Set', 'Reduce weight and continue'),
      ('failure', 'To Failure', 'Push until concentric failure'),
    ];

    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'SELECT SET TYPE • SET ${s.setNumber}',
                  style: AppTypography.hudTag.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: AppSpacing.md),
                ...options.map((opt) {
                  final isCurrent = s.setType == opt.$1;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InkWell(
                      borderRadius: AppSpacing.roundedMd,
                      onTap: () => Navigator.of(ctx).pop(opt.$1),
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? AppColors.primaryMuted
                              : AppColors.surface1,
                          borderRadius: AppSpacing.roundedMd,
                          border: Border.all(
                            color: isCurrent
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    opt.$2,
                                    style: AppTypography.titleMedium.copyWith(
                                      fontSize: 15,
                                      color: isCurrent
                                          ? AppColors.primary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    opt.$3,
                                    style: AppTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (isCurrent)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null && mounted) {
      setState(() => s.setType = selected);
    }
  }

  Widget _buildSetRow(_SetEntry s) {
    final reduceMotion = AppMotion.reduceMotion(context);
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);

    return AnimatedContainer(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: s.isCompleted ? AppColors.primaryMuted : AppColors.bgMain,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(
          color: s.isCompleted
              ? AppColors.primary.withValues(alpha: 0.55)
              : AppColors.border,
          width: s.isCompleted ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: s.isCompleted
                      ? AppColors.primary.withValues(alpha: 0.2)
                      : AppColors.surface2,
                  borderRadius: AppSpacing.roundedSm,
                  border: Border.all(
                    color: s.isCompleted
                        ? AppColors.primary.withValues(alpha: 0.5)
                        : AppColors.border,
                  ),
                ),
                child: Text(
                  'SET ${s.setNumber}',
                  style: AppTypography.hudTag.copyWith(
                    color: s.isCompleted
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              InkWell(
                borderRadius: AppSpacing.roundedSm,
                onTap: () => _showSetTypePicker(s),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: AppSpacing.roundedSm,
                    border: Border.all(
                      color: s.setType == 'normal'
                          ? AppColors.border
                          : AppColors.primary.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _setTypeLabel(s.setType),
                        style: AppTypography.labelSmall.copyWith(
                          color: s.setType == 'normal'
                              ? AppColors.textSecondary
                              : AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: s.setType == 'normal'
                            ? AppColors.textSecondary
                            : AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              AppPressable(
                onTap: () {
                  final willComplete = !s.isCompleted;
                  setState(() => s.isCompleted = willComplete);
                  if (willComplete) {
                    _triggerRestTimer(s.exerciseName);
                  }
                },
                enableHaptics: false,
                child: AnimatedContainer(
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  constraints: const BoxConstraints(minWidth: 84, minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: s.isCompleted ? AppColors.primary : AppColors.surface2,
                    borderRadius: AppSpacing.roundedSm,
                    border: Border.all(
                      color: s.isCompleted
                          ? AppColors.primary
                          : AppColors.borderStrong,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        s.isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.check_rounded,
                        size: 18,
                        color: s.isCompleted
                            ? AppColors.onPrimary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        s.isCompleted ? 'DONE' : 'LOG',
                        style: AppTypography.badge.copyWith(
                          color: s.isCompleted
                              ? AppColors.onPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _buildStepperField(
                  label: s.isTimed ? 'SEC' : 'KG',
                  controller:
                      s.isTimed ? s.durationController : s.weightController,
                  hintText: s.isTimed ? '30' : 'BW',
                  step: s.isTimed ? 5.0 : 2.5,
                  allowDecimal: !s.isTimed,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStepperField(
                  label: s.isTimed ? 'KG' : 'REPS',
                  controller: s.isTimed ? s.weightController : s.repsController,
                  hintText: s.isTimed ? '0' : '10',
                  step: s.isTimed ? 2.5 : 1.0,
                  allowDecimal: s.isTimed,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepperField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    required double step,
    required bool allowDecimal,
  }) {
    return _StepperNumberInput(
      label: label,
      controller: controller,
      hintText: hintText,
      step: step,
      allowDecimal: allowDecimal,
    );
  }

  Widget _buildNotesInput() {
    return HudPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SESSION REFLECTIONS & NOTES', style: AppTypography.hudTag),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            controller: _notesController,
            maxLines: 2,
            style: AppTypography.bodySmall.copyWith(color: AppColors.textPrimary),
            decoration: InputDecoration(
              filled: false,
              fillColor: Colors.transparent,
              hintText: 'e.g., Felt strong on bench press, bumped up 2.5kg...',
              hintStyle: AppTypography.rawTextMuted,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyBottomBar() {
    final completed = _completedSetsCount;
    final total = _totalSetsCount;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface2,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('SESSION PROGRESS', style: AppTypography.hudTag),
                  Text(
                    '$completed / $total SETS LOGGED',
                    style: AppTypography.badge.copyWith(
                      color: completed > 0
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              PrimaryButton(
                text: 'COMPLETE & SAVE SESSION',
                icon: Icons.check_circle_outline_rounded,
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _saveSession,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveSession() async {
    final setsList = <WorkoutSessionSet>[];
    for (final sets in _exerciseSets.values) {
      for (final s in sets) {
        if (!s.isCompleted) continue; // Only completed sets are sent!
        final reps = int.tryParse(s.repsController.text.trim()) ?? 0;
        final weightText = s.weightController.text.trim();
        final weight = weightText.isEmpty ? null : double.tryParse(weightText);
        final durText = s.durationController.text.trim();
        final duration = durText.isEmpty ? null : int.tryParse(durText);
        setsList.add(WorkoutSessionSet(
          id: '',
          exerciseId: s.exerciseId,
          exerciseName: s.exerciseName,
          setNumber: s.setNumber,
          reps: reps,
          weightKg: weight,
          durationSeconds: duration,
          rpe: s.rpe,
          setType: s.setType,
        ));
      }
    }

    if (setsList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please mark at least one completed set before saving.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final today = DateTime.now();
    final dateStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final notifier = ref.read(workoutsNotifierProvider.notifier);
    final session = await notifier.logSession(
      splitId: widget.split.id,
      splitDayId: widget.day.id,
      label: widget.day.name,
      sessionDate: dateStr,
      notes: _notesController.text.trim(),
      sets: setsList,
    );

    if (!mounted) return;
    if (session != null) {
      if (session.xp != null) {
        ref.read(systemFeedbackProvider.notifier).recordXpGain(
              xpGained: session.xpGained,
              newXp: session.xp!,
              newLevel: session.newLevel ?? session.level,
              xpIntoLevel: session.xpIntoLevel,
              xpForNextLevel: session.xpForNextLevel,
              oldLevel: session.oldLevel,
              oldRank: session.oldRank,
              newRank: session.newRank,
              source: 'workout',
              label: session.newPrs.isNotEmpty
                  ? '${session.dayLabel} (${session.newPrs.length} PR)'
                  : session.dayLabel,
              statType: 'STR',
            );
      }

      final refreshedQuest =
          await ref.read(hunterNotifierProvider.notifier).refreshTodayQuest();
      if (!mounted) return;
      setState(() => _isSaving = false);

      final xpText = session.xpGained > 0 ? ' +${session.xpGained} EXP.' : '';
      final prText = session.newPrs.isNotEmpty
          ? ' ${session.newPrs.length} New PR!'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text(
            'Session saved.$xpText$prText Quest progress updated.',
            style: AppTypography.rawOnPrimaryBold,
          ),
        ),
      );

      if (refreshedQuest != null &&
          !refreshedQuest.isCompleted &&
          refreshedQuest.allItemsFinished) {
        await _showClaimQuestDialog(refreshedQuest.rewardXp);
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } else {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _showClaimQuestDialog(int rewardXp) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool isClaiming = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.bgCardSolid,
              shape: RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedLg,
                side: const BorderSide(color: AppColors.secondary, width: 2),
              ),
              title: Row(
                children: [
                  const Icon(Icons.military_tech, color: AppColors.secondary, size: 28),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'DAILY TRIAL COMPLETE',
                      style: AppTypography.headingSmall.copyWith(color: AppColors.secondary),
                    ),
                  ),
                ],
              ),
              content: Text(
                'All mandatory trials have been verified from your logged sets. Claim your rewards now (+$rewardXp EXP & stat upgrades).',
                style: AppTypography.bodyMedium,
              ),
              actions: [
                TextButton(
                  onPressed: isClaiming ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('LATER'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: AppColors.white,
                  ),
                  onPressed: isClaiming
                      ? null
                      : () async {
                          HapticFeedback.heavyImpact();
                          setDialogState(() => isClaiming = true);
                          final ok = await ref
                              .read(hunterNotifierProvider.notifier)
                              .completeQuest();
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop();
                          }
                          if (ok && mounted) {
                            final msg = ref.read(hunterNotifierProvider).lastRewardMessage ??
                                'Quest rewards claimed!';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppColors.secondary,
                                content: Text(
                                  msg,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          }
                        },
                  child: isClaiming
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                        )
                      : Text('CLAIM (+$rewardXp EXP)'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _StepperNumberInput extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String hintText;
  final double step;
  final bool allowDecimal;

  const _StepperNumberInput({
    required this.label,
    required this.controller,
    required this.hintText,
    required this.step,
    required this.allowDecimal,
  });

  @override
  State<_StepperNumberInput> createState() => _StepperNumberInputState();
}

class _StepperNumberInputState extends State<_StepperNumberInput> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (mounted && _isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _adjust(double delta) {
    HapticFeedback.selectionClick();
    final current = double.tryParse(widget.controller.text.trim()) ?? 0.0;
    final next = (current + delta).clamp(0.0, 9999.0);
    if (!widget.allowDecimal || next == next.roundToDouble()) {
      widget.controller.text = next.toInt().toString();
    } else {
      widget.controller.text = next.toStringAsFixed(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: AppTypography.hudTag),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: AppColors.surface2,
            borderRadius: AppSpacing.roundedSm,
            border: Border.all(
              color: _isFocused ? AppColors.primary : AppColors.borderStrong,
              width: _isFocused ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              InkWell(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(AppSpacing.radiusSm),
                ),
                onTap: () => _adjust(-widget.step),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.remove_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  focusNode: _focusNode,
                  controller: widget.controller,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: widget.allowDecimal,
                  ),
                  style: AppTypography.monoTimer.copyWith(fontSize: 15),
                  cursorColor: AppColors.primary,
                  decoration: InputDecoration(
                    filled: false,
                    fillColor: Colors.transparent,
                    hintText: widget.hintText,
                    hintStyle: AppTypography.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    isCollapsed: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              InkWell(
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(AppSpacing.radiusSm),
                ),
                onTap: () => _adjust(widget.step),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.add_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

