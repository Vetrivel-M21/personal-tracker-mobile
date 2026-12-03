import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/exp_bar.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/level_badge.dart';
import '../../../widgets/rank_badge.dart';
import '../models/hunter_models.dart';
import '../providers/hunter_provider.dart';

class HunterProfileScreen extends ConsumerWidget {
  const HunterProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(hunterNotifierProvider);
    final profile = state.profile;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text('HUNTER STATUS', style: AppTypography.headingMedium),
      ),
      body: state.isLoading && profile == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : profile == null
              ? _buildError(ref)
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async =>
                      ref.read(hunterNotifierProvider.notifier).load(),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppStaggeredEntrance(
                          index: 0,
                          child: _buildHunterIDCard(profile),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppStaggeredEntrance(
                          index: 1,
                          child: _buildStatsParametersCard(context, profile.stats),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppStaggeredEntrance(
                          index: 2,
                          child: _buildShieldsCard(profile.stats.streakShields),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppStaggeredEntrance(
                          index: 3,
                          child: _buildTitlesCard(
                              profile.titles, profile.activeTitle),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppStaggeredEntrance(
                          index: 4,
                          child: _buildXPEventsLedger(profile.recentXpEvents),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildHunterIDCard(HunterProfile profile) {
    return HudPanel(
      useHeroGradient: true,
      showBrackets: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('HUNTER IDENTIFICATION', style: AppTypography.hudTag),
              RankBadge(rank: profile.rank),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              LevelBadge(level: profile.level),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  profile.name,
                  style: AppTypography.headingLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (profile.activeTitle != null &&
              profile.activeTitle!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.14),
                borderRadius: AppSpacing.roundedSm,
                border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.45)),
              ),
              child: Text(
                'TITLE • ${profile.activeTitle!.toUpperCase()}',
                style: AppTypography.hudTag.copyWith(color: AppColors.gold),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ExpBar(
            xpIntoLevel: profile.xpIntoLevel,
            xpForNextLevel: profile.xpForNextLevel,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsParametersCard(BuildContext context, HunterStats stats) {
    return HudPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('HUNTER PARAMETERS', style: AppTypography.hudTag),
          const SizedBox(height: AppSpacing.md),
          _buildStatMeterRow(
            context,
            'STRENGTH (STR)',
            stats.str,
            AppColors.danger,
            Icons.fitness_center_rounded,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildStatMeterRow(
            context,
            'AGILITY (AGI)',
            stats.agi,
            AppColors.primary,
            Icons.directions_run_rounded,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildStatMeterRow(
            context,
            'VITALITY (VIT)',
            stats.vit,
            AppColors.success,
            Icons.favorite_rounded,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildStatMeterRow(
            context,
            'ENDURANCE (END)',
            stats.end,
            AppColors.gold,
            Icons.bolt_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildStatMeterRow(
    BuildContext context,
    String label,
    int value,
    Color color,
    IconData icon,
  ) {
    final progress = (value / 100.0).clamp(0.08, 1.0);
    final reduce = AppMotion.reduceMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  label,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            AppCountUpText(
              target: value,
              style: AppTypography.badge.copyWith(color: color, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 7,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.bgMain,
            borderRadius: AppSpacing.roundedFull,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: progress),
            duration: reduce ? Duration.zero : AppMotion.ring,
            curve: Curves.easeOutCubic,
            builder: (context, val, _) {
              return FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: val,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: AppSpacing.roundedFull,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildShieldsCard(int shields) {
    return HudPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.shield_rounded,
                color: AppColors.gold, size: 26),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('STREAK SHIELDS', style: AppTypography.hudTag),
                const SizedBox(height: 2),
                Text(
                  '$shields Shield${shields == 1 ? "" : "s"} Banked',
                  style: AppTypography.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  'Automatically absorbs 1 missed daily trial to protect your streak.',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitlesCard(List<UserTitle> titles, String? activeTitle) {
    return HudPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_rounded,
                  color: AppColors.gold, size: 18),
              const SizedBox(width: AppSpacing.sm),
              Text('UNLOCKED TITLES', style: AppTypography.hudTag),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (titles.isEmpty)
            Text(
              'Complete daily trials or rank up to unlock hunter titles.',
              style: AppTypography.bodySmall,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: titles.map((t) {
                final isActive = t.titleName == activeTitle;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.gold.withValues(alpha: 0.14)
                        : AppColors.surface2,
                    borderRadius: AppSpacing.roundedSm,
                    border: Border.all(
                      color: isActive
                          ? AppColors.gold.withValues(alpha: 0.6)
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isActive) ...[
                        const Icon(Icons.check_rounded,
                            size: 13, color: AppColors.gold),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        t.titleName,
                        style: AppTypography.labelSmall.copyWith(
                          color: isActive
                              ? AppColors.gold
                              : AppColors.textSecondary,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildXPEventsLedger(List<XPEvent> events) {
    return HudPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history_rounded,
                  color: AppColors.textMuted, size: 18),
              const SizedBox(width: AppSpacing.sm),
              Text('SYSTEM EXP LEDGER', style: AppTypography.hudTag),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (events.isEmpty)
            Text('No recorded EXP transactions yet.',
                style: AppTypography.bodySmall)
          else
            ...events.map((ev) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ev.source.toUpperCase(),
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            ev.createdAt,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '+${ev.amount} EXP',
                      style: AppTypography.badge.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildError(WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: HudPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: AppColors.danger, size: 40),
              const SizedBox(height: AppSpacing.md),
              Text('Failed to load Hunter Profile',
                  style: AppTypography.headingMedium),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                text: 'Retry',
                icon: Icons.refresh_rounded,
                onPressed: () =>
                    ref.read(hunterNotifierProvider.notifier).load(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
