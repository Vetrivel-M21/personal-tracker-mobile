import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';

class ExpBar extends StatelessWidget {
  final int xpIntoLevel;
  final int xpForNextLevel;
  final String label;
  final bool animateCountUp;
  final String? trailingText;

  const ExpBar({
    super.key,
    required this.xpIntoLevel,
    required this.xpForNextLevel,
    this.label = 'EXP PROGRESS',
    this.animateCountUp = false,
    this.trailingText,
  });

  @override
  Widget build(BuildContext context) {
    final double percent = xpForNextLevel > 0
        ? (xpIntoLevel / xpForNextLevel).clamp(0.0, 1.0)
        : 0.0;
    final reduce = AppMotion.reduceMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTypography.hudTag.copyWith(
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (trailingText != null)
              Text(
                trailingText!,
                style: AppTypography.badge.copyWith(color: AppColors.primary),
              )
            else if (animateCountUp)
              AppCountUpText(
                target: xpIntoLevel,
                suffix: ' / $xpForNextLevel XP',
                style: AppTypography.badge.copyWith(color: AppColors.primary),
                maxLines: 1,
              )
            else
              Text(
                '$xpIntoLevel / $xpForNextLevel XP',
                style: AppTypography.badge.copyWith(color: AppColors.primary),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          height: AppSpacing.progressBarHeight,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.bgMain,
            borderRadius: AppSpacing.roundedFull,
            border: Border.all(color: AppColors.border),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: percent),
            duration: reduce ? Duration.zero : AppMotion.ring,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.cyanActionGradient,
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
}
