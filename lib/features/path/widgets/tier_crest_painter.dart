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
  final bool isLocked;
  final bool isCurrent;

  const TierCrestWidget({
    super.key,
    required this.level,
    this.size = 44,
    this.isLocked = false,
    this.isCurrent = false,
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
          painter: TierCrestPainter(
            tier: tier,
            isLocked: isLocked,
            isCurrent: isCurrent,
          ),
        ),
      ),
    );
  }
}

class TierCrestPainter extends CustomPainter {
  final AscensionTier tier;
  final bool isLocked;
  final bool isCurrent;

  const TierCrestPainter({
    required this.tier,
    this.isLocked = false,
    this.isCurrent = false,
  });

  String get _emblemText {
    switch (tier.rank.toUpperCase()) {
      case 'NATIONAL':
        return 'NAT';
      case 'MONARCH':
        return 'MNC';
      case 'APEX':
        return 'APX';
      case 'MYTHIC':
        return 'MYT';
      case 'ASCENDED':
        return 'ASC';
      default:
        return tier.rank.toUpperCase();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.43;
    final accent = isLocked
        ? tier.color.withValues(alpha: 0.45)
        : tier.color;

    // Outer orbital halo for S+ or active current crest
    if ((tier.from >= 50 || isCurrent) && !isLocked) {
      canvas.drawCircle(
        center,
        radius * 1.1,
        Paint()
          ..color = accent.withValues(alpha: isCurrent ? 0.42 : 0.28)
          ..strokeWidth = (size.width * 0.025).clamp(1.0, 2.0)
          ..style = PaintingStyle.stroke,
      );
    }

    Path buildShield(double r) {
      return Path()
        ..moveTo(center.dx, center.dy - r)
        ..lineTo(center.dx + r * 0.88, center.dy - r * 0.38)
        ..lineTo(center.dx + r * 0.74, center.dy + r * 0.56)
        ..lineTo(center.dx, center.dy + r)
        ..lineTo(center.dx - r * 0.74, center.dy + r * 0.56)
        ..lineTo(center.dx - r * 0.88, center.dy - r * 0.38)
        ..close();
    }

    final outerPath = buildShield(radius);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Carved dark metallic surface fill
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.surface2,
          Color.lerp(AppColors.surface1, accent, isLocked ? 0.08 : 0.22)!,
        ],
      ).createShader(rect)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = accent
      ..strokeWidth = (size.width * 0.055).clamp(1.4, 3.0)
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(outerPath, fillPaint);
    canvas.drawPath(outerPath, strokePaint);

    // Subtle upper edge bevel highlight
    final topBevel = Path()
      ..moveTo(center.dx - radius * 0.76, center.dy - radius * 0.32)
      ..lineTo(center.dx, center.dy - radius * 0.86)
      ..lineTo(center.dx + radius * 0.76, center.dy - radius * 0.32);
    canvas.drawPath(
      topBevel,
      Paint()
        ..color = AppColors.topHighlight
        ..strokeWidth = (size.width * 0.025).clamp(1.0, 1.8)
        ..style = PaintingStyle.stroke,
    );

    // Inner crest rim for B-rank and above
    if (tier.from >= 30) {
      final innerPath = buildShield(radius * 0.78);
      canvas.drawPath(
        innerPath,
        Paint()
          ..color = accent.withValues(alpha: isLocked ? 0.25 : 0.45)
          ..strokeWidth = 1.0
          ..style = PaintingStyle.stroke,
      );
    }

    // Crown chevron notch for D-rank and above
    if (tier.from >= 10) {
      final crownY = center.dy - radius * 0.62;
      final crownSpan = radius * 0.22;
      final crownPath = Path()
        ..moveTo(center.dx - crownSpan, crownY + crownSpan * 0.5)
        ..lineTo(center.dx, crownY)
        ..lineTo(center.dx + crownSpan, crownY + crownSpan * 0.5);
      canvas.drawPath(
        crownPath,
        Paint()
          ..color = accent.withValues(alpha: isLocked ? 0.35 : 0.85)
          ..strokeWidth = (size.width * 0.035).clamp(1.0, 2.0)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }

    // Subtle orbital accent pips on National / Monarch
    if (tier.from >= 70 && !isLocked) {
      final dotPaint = Paint()..color = accent;
      for (int i = 0; i < 4; i++) {
        final angle = (math.pi / 2) * i + math.pi / 4;
        final offset = Offset(
          center.dx + math.cos(angle) * radius * 1.06,
          center.dy + math.sin(angle) * radius * 1.06,
        );
        canvas.drawCircle(offset, (size.width * 0.04).clamp(1.5, 2.8), dotPaint);
      }
    }

    final emblem = _emblemText;
    final fontSize = emblem.length >= 3
        ? size.width * 0.23
        : emblem.length == 2
            ? size.width * 0.28
            : size.width * 0.35;

    final tp = TextPainter(
      text: TextSpan(
        text: emblem,
        style: AppTypography.levelNumber.copyWith(
          color: isLocked ? AppColors.textMuted : accent,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: emblem.length >= 2 ? 0.2 : -0.3,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant TierCrestPainter oldDelegate) =>
      oldDelegate.tier.rank != tier.rank ||
      oldDelegate.tier.color != tier.color ||
      oldDelegate.isLocked != isLocked ||
      oldDelegate.isCurrent != isCurrent;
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
      duration: AppMotion.ring * 4,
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.isRankUp && !reduce)
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (_, child) {
                      final scale = 1.0 + _controller.value * 0.25;
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: TierCrestWidget(
                      level: widget.newLevel,
                      size: AppSpacing.crestSizeLg * 1.5,
                      isCurrent: true,
                    ),
                  )
                else
                  TierCrestWidget(
                    level: widget.newLevel,
                    size: AppSpacing.crestSizeLg * 1.5,
                    isCurrent: true,
                  ),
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
                  textAlign: TextAlign.center,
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
