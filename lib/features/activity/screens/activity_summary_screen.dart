import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../models/activity_models.dart';
import '../providers/activity_provider.dart';

class ActivitySummaryScreen extends ConsumerStatefulWidget {
  const ActivitySummaryScreen({super.key});

  @override
  ConsumerState<ActivitySummaryScreen> createState() =>
      _ActivitySummaryScreenState();
}

class _ActivitySummaryScreenState extends ConsumerState<ActivitySummaryScreen> {
  int? _selectedDayIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(activityNotifierProvider.notifier).refresh();
      }
    });
  }

  Future<void> _showGoalsSheet(DailyActivityModel today) async {
    final stepCtrl = TextEditingController(text: '${today.stepGoal}');
    final minCtrl = TextEditingController(text: '${today.activeGoalMinutes}');
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.lg,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Activity Goals', style: AppTypography.headingMedium),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: stepCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Daily Step Goal (1,000 – 50,000)',
                ),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null || n < 1000 || n > 50000) {
                    return 'Enter a goal between 1,000 and 50,000';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: minCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Daily Active Time Goal (5 – 300 min)',
                ),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null || n < 5 || n > 300) {
                    return 'Enter minutes between 5 and 300';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                text: 'Save Goals',
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final ok = await ref
                      .read(activityNotifierProvider.notifier)
                      .updateGoals(
                        stepGoal: int.parse(stepCtrl.text),
                        activeGoalMinutes: int.parse(minCtrl.text),
                      );
                  if (ctx.mounted && ok) Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showManualLogSheet(DailyActivityModel today) async {
    final stepCtrl = TextEditingController(text: '${today.steps}');
    final minCtrl = TextEditingController(text: '${today.activeMinutes}');
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.lg,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Log Today\'s Activity', style: AppTypography.headingMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Use this if your device lacks a step sensor or you trained without your phone.',
                style: AppTypography.bodySmall
                    .copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: stepCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Today\'s Steps'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null || n < 0 || n > 250000) {
                    return 'Enter steps between 0 and 250,000';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: minCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration:
                    const InputDecoration(labelText: 'Active Minutes Today'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null || n < 0 || n > 1440) {
                    return 'Enter minutes between 0 and 1,440';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                text: 'Save Activity',
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  await ref.read(activityNotifierProvider.notifier).syncToday(
                        manualSteps: int.parse(stepCtrl.text),
                        manualActiveMinutes: int.parse(minCtrl.text),
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activity = ref.watch(activityNotifierProvider);
    final today = activity.today;
    final summary = activity.summary;
    final days = summary.days;
    final maxSteps = days.fold<int>(
      today.stepGoal,
      (m, d) => d.steps > m ? d.steps : m,
    );
    final selectedDay = (_selectedDayIndex != null &&
            _selectedDayIndex! >= 0 &&
            _selectedDayIndex! < days.length)
        ? days[_selectedDayIndex!]
        : null;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        backgroundColor: AppColors.bgMain,
        title: Text('Step & Active Summary', style: AppTypography.headingMedium),
        actions: [
          IconButton(
            tooltip: 'Edit Goals',
            icon: const Icon(AppIcons.tune, color: AppColors.primary),
            onPressed: () => _showGoalsSheet(today),
          ),
          IconButton(
            tooltip: 'Manual Log',
            icon: const Icon(AppIcons.edit, color: AppColors.textSecondary),
            onPressed: () => _showManualLogSheet(today),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: AppColors.surface1,
        onRefresh: () => ref.read(activityNotifierProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Today Hero Summary
            HudPanel(
              useHeroGradient: true,
              showBrackets: true,
              bracketColor: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TODAY\'S MOVEMENT', style: AppTypography.hudTag),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${today.steps}',
                              style: AppTypography.displayLarge,
                            ),
                            Text(
                              'of ${today.stepGoal} step goal',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: today.activeGoalMet
                              ? AppColors.successMuted
                              : AppColors.warningMuted,
                          borderRadius: AppSpacing.roundedMd,
                          border: Border.all(
                            color: (today.activeGoalMet
                                    ? AppColors.success
                                    : AppColors.gold)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${today.activeMinutes} min',
                              style: AppTypography.titleMedium.copyWith(
                                color: today.activeGoalMet
                                    ? AppColors.success
                                    : AppColors.gold,
                              ),
                            ),
                            Text(
                              'ACTIVE TIME',
                              style: AppTypography.hudTag.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: AppSpacing.roundedFull,
                    child: LinearProgressIndicator(
                      value: today.stepProgress,
                      minHeight: 7,
                      backgroundColor: AppColors.surface2,
                      color: today.stepGoalMet
                          ? AppColors.success
                          : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Distance: ${today.distanceKm.toStringAsFixed(2)} km',
                        style: AppTypography.bodySmall,
                      ),
                      Text(
                        'Est. Burn: ${today.caloriesKcal} kcal',
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Period Selector (7D / 14D / 30D)
            Row(
              children: [7, 14, 30].map((d) {
                final active = activity.summaryDays == d;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: d == 30 ? 0 : AppSpacing.sm),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpacing.minTouchTarget,
                      ),
                      child: InkWell(
                        borderRadius: AppSpacing.roundedMd,
                        onTap: () {
                          setState(() => _selectedDayIndex = null);
                          ref
                              .read(activityNotifierProvider.notifier)
                              .loadSummary(d);
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primaryMuted
                                : AppColors.surface1,
                            borderRadius: AppSpacing.roundedMd,
                            border: Border.all(
                              color: active
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            '${d}D',
                            style: AppTypography.labelMedium.copyWith(
                              color: active
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),

            // Step Summary Bar Chart
            HudPanel(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'STEP & ACTIVE TREND (${activity.summaryDays}D)',
                        style: AppTypography.hudTag,
                      ),
                      if (selectedDay != null)
                        Text(
                          '${selectedDay.date}: ${selectedDay.steps} steps · ${selectedDay.activeMinutes}m',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (days.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: Center(
                        child: Text(
                          'No step history yet for this period.',
                          style: AppTypography.bodySmall,
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 140,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(days.length, (idx) {
                          final item = days[idx];
                          final ratio = maxSteps > 0
                              ? (item.steps / maxSteps).clamp(0.04, 1.0)
                              : 0.04;
                          final isSelected = _selectedDayIndex == idx;
                          final barColor = item.stepGoalMet
                              ? AppColors.success
                              : AppColors.primary;
                          return Expanded(
                            child: Semantics(
                              label:
                                  '${item.date}: ${item.steps} steps, ${item.activeMinutes} active minutes',
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedDayIndex = idx),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.bottomCenter,
                                          child: FractionallySizedBox(
                                            heightFactor: ratio,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: isSelected
                                                    ? barColor
                                                    : barColor.withValues(
                                                        alpha: 0.72),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (days.length <= 7) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          item.date.length >= 10
                                              ? item.date.substring(8)
                                              : '',
                                          style: AppTypography.labelSmall
                                              .copyWith(fontSize: 10),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Summary Stat Cards
            Row(
              children: [
                Expanded(
                  child: _SummaryStatCard(
                    label: 'TOTAL STEPS',
                    value: '${summary.totalSteps}',
                    sub: '${summary.avgSteps} / day avg',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SummaryStatCard(
                    label: 'ACTIVE TIME',
                    value: '${summary.totalActiveMinutes}m',
                    sub: '${summary.avgActiveMinutes}m / day avg',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _SummaryStatCard(
                    label: 'GOALS MET',
                    value: '${summary.goalsMetDays} / ${activity.summaryDays}',
                    sub: 'days hit target',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SummaryStatCard(
                    label: 'DISTANCE',
                    value: '${summary.totalDistanceKm.toStringAsFixed(1)} km',
                    sub: '${summary.totalCaloriesKcal} kcal est.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SecondaryButton(
              text: 'Log or Adjust Today Manually',
              icon: AppIcons.edit,
              onPressed: () => _showManualLogSheet(today),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;

  const _SummaryStatCard({
    required this.label,
    required this.value,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return HudPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.hudTag),
          const SizedBox(height: 6),
          Text(value, style: AppTypography.headingMedium),
          const SizedBox(height: 2),
          Text(sub, style: AppTypography.bodySmall),
        ],
      ),
    );
  }
}

