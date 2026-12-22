import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/rank_badge.dart';
import '../../sharing/screens/invite_stats_screen.dart';
import '../models/level_up_event.dart';

class LevelUpOverlay extends StatefulWidget {
  final LevelUpEvent event;
  final VoidCallback onContinue;

  const LevelUpOverlay({
    super.key,
    required this.event,
    required this.onContinue,
  });

  static Future<void> show(
    BuildContext context, {
    required LevelUpEvent event,
    required VoidCallback onContinue,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Level Up Celebration',
      barrierColor: AppColors.black.withValues(alpha: 0.82),
      transitionDuration: AppMotion.reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return PopScope(
          canPop: false,
          child: LevelUpOverlay(
            event: event,
            onContinue: () {
              Navigator.of(dialogContext, rootNavigator: true).pop();
              onContinue();
            },
          ),
        );
      },
    );
  }

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<LevelUpOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;

  late final AnimationController _glowController;
  late final Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _fadeAnim = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _scaleAnim = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutBack,
      ),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _glowAnim = Tween<double>(begin: 0.35, end: 0.85).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      if (AppMotion.reduceMotion(context)) {
        _entranceController.value = 1.0;
      } else {
        _entranceController.forward();
        _glowController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    final event = widget.event;
    final isRankUp = event.isRankUp;
    final accentColor = isRankUp ? AppColors.gold : AppColors.rankViolet;
    final statGains = event.nonZeroStatGains;

    final content = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: AnimatedBuilder(
              animation: _glowController,
              builder: (context, child) {
                final glowAlpha = reduceMotion ? 0.55 : _glowAnim.value;
                return HudPanel(
                  useHeroGradient: true,
                  showBrackets: true,
                  bracketColor: accentColor.withValues(alpha: glowAlpha),
                  borderColor: accentColor.withValues(alpha: glowAlpha),
                  earnedGlowColor: accentColor,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: child!,
                );
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'SYSTEM NOTIFICATION',
                    style: AppTypography.hudTag.copyWith(
                      color: accentColor,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.65),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      isRankUp
                          ? Icons.workspace_premium_rounded
                          : Icons.keyboard_double_arrow_up_rounded,
                      color: accentColor,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    isRankUp ? 'RANK UP' : 'LEVEL UP',
                    textAlign: TextAlign.center,
                    style: AppTypography.displayLarge.copyWith(
                      color: accentColor,
                      letterSpacing: 2.0,
                    ),
                  ),
                  if (isRankUp) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'HUNTER LEVEL & RANK ASCENSION',
                      style: AppTypography.hudTag.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: AppSpacing.roundedMd,
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'LV. ${event.oldLevel}',
                          style: AppTypography.levelNumber.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 18,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: accentColor,
                            size: 20,
                          ),
                        ),
                        Text(
                          'LV. ${event.newLevel}',
                          style: AppTypography.levelNumber.copyWith(
                            color: AppColors.textPrimary,
                            fontSize: 24,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isRankUp) ...[
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        RankBadge(rank: event.oldRank, isEarned: false),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: accentColor,
                            size: 16,
                          ),
                        ),
                        RankBadge(rank: event.newRank, isEarned: true),
                      ],
                    ),
                  ],
                  if (event.xpGained > 0) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryMuted,
                        borderRadius: AppSpacing.roundedFull,
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        '+${event.xpGained} EXP',
                        style: AppTypography.badge.copyWith(
                          color: AppColors.primary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  if (statGains.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      alignment: WrapAlignment.center,
                      children: statGains.entries.map((entry) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successMuted,
                            borderRadius: AppSpacing.roundedSm,
                            border: Border.all(
                              color: AppColors.success.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            '${entry.key} +${entry.value}',
                            style: AppTypography.badge.copyWith(
                              color: AppColors.success,
                              fontSize: 11,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  if (event.unlockedTitle != null &&
                      event.unlockedTitle!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningMuted,
                        borderRadius: AppSpacing.roundedSm,
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'TITLE UNLOCKED: ${event.unlockedTitle}',
                        textAlign: TextAlign.center,
                        style: AppTypography.badge.copyWith(
                          color: AppColors.gold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    text: 'CONTINUE',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      widget.onContinue();
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SecondaryButton(
                    text: 'INVITE & SHARE RANK',
                    icon: Icons.share_rounded,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      final nav = Navigator.of(context);
                      widget.onContinue();
                      nav.push(
                        MaterialPageRoute(
                          builder: (_) => const InviteStatsScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (reduceMotion) {
      return content;
    }

    return FadeTransition(
      opacity: _fadeAnim,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: content,
      ),
    );
  }
}

