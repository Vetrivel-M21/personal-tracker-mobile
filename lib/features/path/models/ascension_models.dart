import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class AscensionTier {
  final int from;
  final int to;
  final String rank;
  final String name;
  final Color color;
  final String rewardTitle;

  const AscensionTier({
    required this.from,
    required this.to,
    required this.rank,
    required this.name,
    required this.color,
    required this.rewardTitle,
  });
}

enum AscensionNodeState { cleared, current, next, locked }

const List<AscensionTier> kAscensionTiers = [
  AscensionTier(from: 1, to: 9, rank: 'E', name: 'Awakening', color: AppColors.rankE, rewardTitle: 'Awakened'),
  AscensionTier(from: 10, to: 19, rank: 'D', name: 'Initiate', color: AppColors.rankD, rewardTitle: 'E-Rank Initiate'),
  AscensionTier(from: 20, to: 29, rank: 'C', name: 'Vanguard', color: AppColors.rankC, rewardTitle: 'Vanguard'),
  AscensionTier(from: 30, to: 39, rank: 'B', name: 'Elite', color: AppColors.rankB, rewardTitle: 'Elite'),
  AscensionTier(from: 40, to: 49, rank: 'A', name: 'Champion', color: AppColors.rankA, rewardTitle: 'Champion'),
  AscensionTier(from: 50, to: 59, rank: 'S', name: 'Paragon', color: AppColors.rankS, rewardTitle: 'Paragon'),
  AscensionTier(from: 60, to: 69, rank: 'SS', name: 'Titan', color: AppColors.rankSS, rewardTitle: 'Titan'),
  AscensionTier(from: 70, to: 79, rank: 'SSS', name: 'Legend', color: AppColors.rankSSS, rewardTitle: 'Legend'),
  AscensionTier(from: 80, to: 89, rank: 'Apex', name: 'Apex', color: AppColors.rankApex, rewardTitle: 'Apex'),
  AscensionTier(from: 90, to: 98, rank: 'Mythic', name: 'Mythic', color: AppColors.rankMythic, rewardTitle: 'Mythic'),
  AscensionTier(from: 99, to: 99, rank: 'Ascended', name: 'Ascended', color: AppColors.rankAscended, rewardTitle: 'Ascended'),
];

AscensionTier tierForLevel(int level) {
  if (level < 1) return kAscensionTiers.first;
  if (level >= 99) return kAscensionTiers.last;
  for (final t in kAscensionTiers) {
    if (level >= t.from && level <= t.to) return t;
  }
  return kAscensionTiers.first;
}

int levelFromXP(int xp) {
  if (xp <= 0) return 1;
  final lvl = math.sqrt(xp / 50.0).floor() + 1;
  return lvl.clamp(1, 99);
}

int totalXPForLevel(int level) {
  if (level <= 1) return 0;
  final capped = level.clamp(1, 99);
  return (capped - 1) * (capped - 1) * 50;
}

int? estimateDaysToLevel(int targetLevel, int currentXP, double avgXPPerDay) {
  if (avgXPPerDay <= 0) return null;
  final targetXP = totalXPForLevel(targetLevel);
  if (currentXP >= targetXP) return 0;
  return ((targetXP - currentXP) / avgXPPerDay).ceil();
}

AscensionNodeState nodeStateForLevel(int nodeLevel, int currentLevel) {
  if (nodeLevel < currentLevel) return AscensionNodeState.cleared;
  if (nodeLevel == currentLevel) return AscensionNodeState.current;
  if (nodeLevel == currentLevel + 1) return AscensionNodeState.next;
  return AscensionNodeState.locked;
}

bool isMilestoneLevel(int level) => level % 10 == 0 || level == 99;
