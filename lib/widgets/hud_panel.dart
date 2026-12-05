import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';

/// System HUD container: near-black 3-step elevation with 1px hairline border,
/// optional subtle corner brackets for hero/mission-briefing panels, and
/// earned-moment glow strictly when [earnedGlowColor] is provided.
class HudPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final Color? borderColor;
  final double borderWidth;
  final Color? backgroundColor;
  final bool useHeroGradient;
  final bool showBrackets;
  final Color bracketColor;
  final Color? earnedGlowColor;

  const HudPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderRadius,
    this.borderColor,
    this.borderWidth = 1.0,
    this.backgroundColor,
    this.useHeroGradient = false,
    this.showBrackets = false,
    this.bracketColor = AppColors.borderStrong,
    this.earnedGlowColor,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppSpacing.roundedLg;
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: useHeroGradient ? null : (backgroundColor ?? AppColors.surface1),
        gradient: useHeroGradient ? AppColors.heroSurfaceGradient : null,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ??
              (useHeroGradient ? AppColors.borderStrong : AppColors.border),
          width: borderWidth,
        ),
        boxShadow: earnedGlowColor != null
            ? [AppColors.earnedGlow(earnedGlowColor!)]
            : null,
      ),
      child: child,
    );

    if (!showBrackets) return box;

    return CustomPaint(
      foregroundPainter: _HudBracketPainter(
        color: bracketColor,
        radius: AppSpacing.radiusLg,
      ),
      child: box,
    );
  }
}

class _HudBracketPainter extends CustomPainter {
  final Color color;
  final double radius;

  _HudBracketPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const len = 12.0;
    const inset = 1.0;

    // Top-left
    canvas.drawLine(
      const Offset(inset, inset + len),
      const Offset(inset, inset),
      paint,
    );
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset + len, inset),
      paint,
    );

    // Top-right
    canvas.drawLine(
      Offset(size.width - inset - len, inset),
      Offset(size.width - inset, inset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(size.width - inset, inset + len),
      paint,
    );

    // Bottom-left
    canvas.drawLine(
      Offset(inset, size.height - inset - len),
      Offset(inset, size.height - inset),
      paint,
    );
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(inset + len, size.height - inset),
      paint,
    );

    // Bottom-right
    canvas.drawLine(
      Offset(size.width - inset - len, size.height - inset),
      Offset(size.width - inset, size.height - inset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - inset, size.height - inset - len),
      Offset(size.width - inset, size.height - inset),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _HudBracketPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

