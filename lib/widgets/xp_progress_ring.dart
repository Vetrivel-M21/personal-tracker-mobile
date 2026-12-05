import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_motion.dart';

/// Animated circular progress ring for XP / level progress.
/// Respects [AppMotion.reduceMotion] and applies earned glow only when enabled.
class XpProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;
  final Color? secondaryColor;
  final bool showEarnedGlow;
  final Widget? center;

  const XpProgressRing({
    super.key,
    required this.progress,
    this.size = 72.0,
    this.strokeWidth = 5.0,
    this.trackColor = AppColors.surface3,
    this.progressColor = AppColors.primary,
    this.secondaryColor,
    this.showEarnedGlow = false,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final target = progress.clamp(0.0, 1.0);
    final reduce = AppMotion.reduceMotion(context);

    return Container(
      width: size,
      height: size,
      decoration: showEarnedGlow
          ? BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [AppColors.earnedGlow(progressColor)],
            )
          : null,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: target),
        duration: reduce ? Duration.zero : AppMotion.ring,
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return CustomPaint(
            painter: _XpRingPainter(
              progress: value,
              strokeWidth: strokeWidth,
              trackColor: trackColor,
              progressColor: progressColor,
              secondaryColor: secondaryColor ?? progressColor,
            ),
            child: Center(child: child),
          );
        },
        child: center,
      ),
    );
  }
}

class _XpRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;
  final Color secondaryColor;

  const _XpRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    final arcPaint = Paint()
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: 2 * math.pi,
        colors: [secondaryColor, progressColor],
        transform: const GradientRotation(startAngle),
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _XpRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor ||
      oldDelegate.secondaryColor != secondaryColor;
}

