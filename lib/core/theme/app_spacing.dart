import 'package:flutter/material.dart';

/// 8pt spacing grid, 16-24dp radii, and >= 48dp touch targets.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 40.0;

  // Touch Target Rule: 48dp minimum (Android Material + WCAG)
  static const double minTouchTarget = 48.0;

  // Layout & Component Sizing Tokens
  static const double bottomNavClearance = 104.0;
  static const double dragHandleWidth = 36.0;
  static const double dragHandleHeight = 4.0;
  static const double iconBoxSm = 36.0;
  static const double iconBoxMd = 40.0;
  static const double iconBoxLg = 48.0;
  static const double avatarMd = 52.0;
  static const double avatarLg = 60.0;
  static const double weekDotSize = 34.0;
  static const double progressBarHeight = 8.0;
  static const double progressBarThin = 5.0;
  static const double milestoneCardWidth = 176.0;
  static const double pathRailWidth = 44.0;
  static const double pathConnectorX = 22.0;
  static const double crestSizeSm = 36.0;
  static const double crestSizeMd = 48.0;
  static const double crestSizeLg = 72.0;
  static const double ringSizeHero = 72.0;
  static const double nodeSizeStandard = 28.0;
  static const double nodeSizeMilestone = 34.0;
  static const double pathRailChipWidth = 34.0;
  static const double pathRailChipMinWidth = 26.0;
  static const double pathRailChipHeight = 20.0;

  // Radii (16-24dp primary scale; 8dp reserved for inner chips/tags)
  static const double radiusSm = 8.0;
  static const double radiusMd = 16.0;
  static const double radiusLg = 20.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 999.0;
  static const double radiusPill = 999.0;

  static const BorderRadius roundedSm = BorderRadius.all(Radius.circular(radiusSm));
  static const BorderRadius roundedMd = BorderRadius.all(Radius.circular(radiusMd));
  static const BorderRadius roundedLg = BorderRadius.all(Radius.circular(radiusLg));
  static const BorderRadius roundedXl = BorderRadius.all(Radius.circular(radiusXl));
  static const BorderRadius roundedFull = BorderRadius.all(Radius.circular(radiusFull));
  static const BorderRadius roundedPill = BorderRadius.all(Radius.circular(radiusPill));
}
