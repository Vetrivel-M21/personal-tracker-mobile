import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/hud_panel.dart';
import '../providers/xp_feedback_provider.dart';

/// Non-blocking floating System HUD notification banner for XP gains,
/// daily protocol sweeps, and streak milestones.
class SystemFeedbackOverlay extends ConsumerStatefulWidget {
  const SystemFeedbackOverlay({super.key});

  @override
  ConsumerState<SystemFeedbackOverlay> createState() =>
      _SystemFeedbackOverlayState();
}

class _SystemFeedbackOverlayState extends ConsumerState<SystemFeedbackOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _opacity;
  Timer? _hideTimer;

  String _tag = '';
  String _title = '';
  String? _badgeText;
  Color _accent = AppColors.primary;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.standard,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _showNotification({
    required String tag,
    required String title,
    String? badgeText,
    required Color accent,
  }) {
    _hideTimer?.cancel();
    setState(() {
      _tag = tag;
      _title = title;
      _badgeText = badgeText;
      _accent = accent;
      _visible = true;
    });
    if (AppMotion.reduceMotion(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward(from: 0.0);
    }
    _hideTimer = Timer(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      if (AppMotion.reduceMotion(context)) {
        setState(() => _visible = false);
      } else {
        _controller.reverse().then((_) {
          if (mounted) setState(() => _visible = false);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<XpBurstEvent?>(
      systemFeedbackProvider.select((s) => s.latestXpBurst),
      (prev, next) {
        if (next != null && next.sequence != prev?.sequence) {
          final statSuffix =
              next.statType != null ? ' • ${next.statType}' : '';
          _showNotification(
            tag: 'SYSTEM REWARD$statSuffix',
            title: next.label,
            badgeText: '+${next.amount} EXP',
            accent: AppColors.primary,
          );
        }
      },
    );

    ref.listen<SystemBannerEvent?>(
      systemFeedbackProvider.select((s) => s.latestBanner),
      (prev, next) {
        if (next != null && next.sequence != prev?.sequence) {
          _showNotification(
            tag: next.tag,
            title: next.title,
            badgeText: next.isGold ? 'MILESTONE' : 'CLEARED',
            accent: next.isGold ? AppColors.gold : AppColors.success,
          );
        }
      },
    );

    if (!_visible) return const SizedBox.shrink();

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          child: SlideTransition(
            position: _slide,
            child: FadeTransition(
              opacity: _opacity,
              child: GestureDetector(
                onTap: () {
                  _hideTimer?.cancel();
                  setState(() => _visible = false);
                },
                child: HudPanel(
                  backgroundColor: AppColors.surface3,
                  borderColor: _accent.withValues(alpha: 0.7),
                  earnedGlowColor: _accent,
                  showBrackets: true,
                  bracketColor: _accent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.sparkles, size: 18, color: _accent),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tag,
                              style: AppTypography.hudTag.copyWith(
                                color: _accent,
                                fontSize: 9,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _title,
                              style: AppTypography.labelMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (_badgeText != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _accent.withValues(alpha: 0.16),
                            borderRadius: AppSpacing.roundedFull,
                            border: Border.all(
                              color: _accent.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            _badgeText!,
                            style: AppTypography.badge.copyWith(color: _accent),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
