import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import 'hud_panel.dart';
import 'section_header.dart';

/// Labeled group container for structured hub menus.
class MenuSectionGroup extends StatelessWidget {
  final String title;
  final List<MenuActionRow> items;

  const MenuSectionGroup({
    super.key,
    required this.title,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title),
        const SizedBox(height: AppSpacing.sm),
        HudPanel(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < items.length; i++) ...[
                items[i],
                if (i < items.length - 1)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.borderSubtle,
                    indent: AppSpacing.lg + AppSpacing.iconBoxMd + AppSpacing.md,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Interactive menu row with tinted rounded icon container, title, one-line
/// subtitle, optional badge, chevron, and >= 48dp touch target.
class MenuActionRow extends StatelessWidget {
  final IconData icon;
  final Color tintColor;
  final String title;
  final String subtitle;
  final String? badgeText;
  final Color? badgeColor;
  final VoidCallback onTap;

  const MenuActionRow({
    super.key,
    required this.icon,
    this.tintColor = AppColors.primary,
    required this.title,
    required this.subtitle,
    this.badgeText,
    this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBadgeColor = badgeColor ?? tintColor;

    return AppPressable(
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.roundedMd,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSpacing.iconBoxMd,
                    height: AppSpacing.iconBoxMd,
                    decoration: BoxDecoration(
                      color: tintColor.withValues(alpha: 0.14),
                      borderRadius: AppSpacing.roundedSm,
                      border: Border.all(
                        color: tintColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(icon, color: tintColor, size: 20),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: AppTypography.headingSmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitle,
                          style: AppTypography.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (badgeText != null && badgeText!.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: effectiveBadgeColor.withValues(alpha: 0.14),
                        borderRadius: AppSpacing.roundedFull,
                        border: Border.all(
                          color: effectiveBadgeColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        badgeText!,
                        style: AppTypography.badge.copyWith(
                          color: effectiveBadgeColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  const SizedBox(width: AppSpacing.xs),
                  const Icon(
                    AppIcons.chevronRight,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

