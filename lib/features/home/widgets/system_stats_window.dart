import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/hud_panel.dart';
import '../../habits/providers/habits_provider.dart';
import '../../system/providers/hunter_provider.dart';
import '../../system/screens/hunter_profile_screen.dart';

class SystemStatsWindow extends ConsumerWidget {
  const SystemStatsWindow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(hunterNotifierProvider.select((s) => s.profile?.stats));
    final todayQuestCompleted = ref.watch(
      hunterNotifierProvider.select((s) => s.todayQuest?.isCompleted ?? false),
    );
    final disciplinePct = ref.watch(
      habitsNotifierProvider.select((s) => s.todayDisciplinePercent),
    );
    final consistencyPct = ref.watch(
      habitsNotifierProvider.select(
        (s) => s.weeklyConsistencyPercent(
          todayQuestCompleted: todayQuestCompleted,
        ),
      ),
    );

    final str = stats?.str ?? 10;
    final end = stats?.end ?? 10;
    final agi = stats?.agi ?? 10;
    final vit = stats?.vit ?? 10;

    return AppPressable(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const HunterProfileScreen()),
        );
      },
      child: HudPanel(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('SYSTEM PARAMETERS', style: AppTypography.hudTag),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Status Window',
                      style: AppTypography.labelSmall
                          .copyWith(color: AppColors.primary),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      AppIcons.chevronRight,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'STRENGTH',
                    shortCode: 'STR',
                    value: '$str',
                    progress: (str / 100.0).clamp(0.08, 1.0),
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatTile(
                    label: 'ENDURANCE',
                    shortCode: 'END',
                    value: '$end',
                    progress: (end / 100.0).clamp(0.08, 1.0),
                    color: AppColors.gold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'AGILITY',
                    shortCode: 'AGI',
                    value: '$agi',
                    progress: (agi / 100.0).clamp(0.08, 1.0),
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatTile(
                    label: 'VITALITY',
                    shortCode: 'VIT',
                    value: '$vit',
                    progress: (vit / 100.0).clamp(0.08, 1.0),
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'DISCIPLINE',
                    shortCode: 'TODAY',
                    value: '$disciplinePct%',
                    progress: (disciplinePct / 100.0).clamp(0.0, 1.0),
                    color: AppColors.rankViolet,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatTile(
                    label: 'CONSISTENCY',
                    shortCode: '7-DAY',
                    value: '$consistencyPct%',
                    progress: (consistencyPct / 100.0).clamp(0.0, 1.0),
                    color: AppColors.cyanLight,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String shortCode;
  final String value;
  final double progress;
  final Color color;

  const _StatTile({
    required this.label,
    required this.shortCode,
    required this.value,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.hudTag.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 9,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                shortCode,
                style: AppTypography.hudTag.copyWith(
                  color: color,
                  fontSize: 9,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.statNumber.copyWith(
              fontSize: 20,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: AppSpacing.roundedFull,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: progress),
              duration: reduce ? Duration.zero : AppMotion.ring,
              curve: Curves.easeOutCubic,
              builder: (context, val, _) {
                return LinearProgressIndicator(
                  value: val,
                  minHeight: 4,
                  backgroundColor: AppColors.bgMain,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
