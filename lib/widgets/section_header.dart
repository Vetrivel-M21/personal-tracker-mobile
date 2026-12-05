import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';

/// Compact section heading with an optional right-aligned action link.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;
  final Color? actionColor;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
    this.actionColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = actionColor ?? AppColors.primary;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTypography.hudTag.copyWith(
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          AppPressable(
            onTap: onActionTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: AppTypography.labelSmall.copyWith(
                        color: effectiveColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Icon(
                      AppIcons.chevronRight,
                      size: 16,
                      color: effectiveColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

