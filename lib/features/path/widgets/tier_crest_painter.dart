import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../models/ascension_models.dart';

class TierCrestWidget extends StatelessWidget {
  final int level;
  final double size;

  const TierCrestWidget({
    super.key,
    required this.level,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final tier = tierForLevel(level);
    return Semantics(
      label: 'Rank ${tier.rank} ${tier.name} crest',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: TierCrestPainter(tier: tier),
        ),
      ),
    );
  }
}

class TierCrestPainter extends CustomPainter {
  final AscensionTier tier;

  const TierCrestPainter({required this.tier});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;

    final fillPaint = Paint()
      ..color = tier.color.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = tier.color
      ..strokeWidth = (size.width * 0.06).clamp(1.5, 3.5)
      ..style = PaintingStyle.stroke;

    // Outer ring for higher tiers (S+)
    if (tier.from >= 50) {
      canvas.drawCircle(
        center,
        radius * 1.12,
        Paint()
          ..color = tier.color.withValues(alpha: 0.35)
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke,
      );
    }

    // Hex/shield sigil drawn in code
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius * 0.9, center.dy - radius * 0.35)
      ..lineTo(center.dx + radius * 0.72, center.dy + radius * 0.65)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius * 0.72, center.dy + radius * 0.65)
      ..lineTo(center.dx - radius * 0.9, center.dy - radius * 0.35)
      ..close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    // Subtle accent particles on Apex / Mythic / Ascended
    if (tier.from >= 80) {
      final dotPaint = Paint()..color = tier.color;
      for (int i = 0; i < 4; i++) {
        final angle = (math.pi / 2) * i + math.pi / 4;
        final offset = Offset(
          center.dx + math.cos(angle) * radius * 1.08,
          center.dy + math.sin(angle) * radius * 1.08,
        );
        canvas.drawCircle(offset, 2.0, dotPaint);
      }
    }

    final fontSize = tier.rank.length > 2 ? size.width * 0.21 : size.width * 0.34;
    final tp = TextPainter(
      text: TextSpan(
        text: tier.rank,
        style: TextStyle(
          color: tier.color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant TierCrestPainter oldDelegate) =>
      oldDelegate.tier.rank != tier.rank;
}

class LevelUpCutsceneOverlay extends StatefulWidget {
  final int newLevel;
  final bool isRankUp;
  final VoidCallback onDismiss;

  const LevelUpCutsceneOverlay({
    super.key,
    required this.newLevel,
    required this.isRankUp,
    required this.onDismiss,
  });

  @override
  State<LevelUpCutsceneOverlay> createState() => _LevelUpCutsceneOverlayState();
}

class _LevelUpCutsceneOverlayState extends State<LevelUpCutsceneOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    HapticFeedback.lightImpact();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..forward();
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    final tier = tierForLevel(widget.newLevel);

    return GestureDetector(
      onTap: widget.onDismiss,
      child: Material(
        color: AppColors.bgMain.withValues(alpha: 0.92),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.isRankUp && !reduce)
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (_, child) {
                      final scale = 1.0 + _controller.value * 0.35;
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: TierCrestWidget(level: widget.newLevel, size: 108),
                  )
                else
                  TierCrestWidget(level: widget.newLevel, size: 108),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  widget.isRankUp
                      ? 'RANK UP: ${tier.rank} — ${tier.name}'
                      : 'LEVEL ${widget.newLevel}',
                  style: AppTypography.displayMedium.copyWith(color: tier.color),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Reward unlocked: ${tier.rewardTitle}',
                  style: AppTypography.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Tap anywhere to continue',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
