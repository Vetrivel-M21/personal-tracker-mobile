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
  AscensionTier(from: 10, to: 19, rank: 'D', name: 'Initiate', color: AppColors.rankD, rewardTitle: 'D-Rank Initiate'),
  AscensionTier(from: 20, to: 29, rank: 'C', name: 'Vanguard', color: AppColors.rankC, rewardTitle: 'C-Rank Vanguard'),
  AscensionTier(from: 30, to: 39, rank: 'B', name: 'Elite', color: AppColors.rankB, rewardTitle: 'B-Rank Elite'),
  AscensionTier(from: 40, to: 49, rank: 'A', name: 'Champion', color: AppColors.rankA, rewardTitle: 'A-Rank Champion'),
  AscensionTier(from: 50, to: 69, rank: 'S', name: 'S-Rank Hunter', color: AppColors.rankS, rewardTitle: 'S-Rank Hunter'),
  AscensionTier(from: 70, to: 89, rank: 'National', name: 'National Level', color: AppColors.rankNational, rewardTitle: 'National Level Hunter'),
  AscensionTier(from: 90, to: 99, rank: 'Monarch', name: 'Shadow Monarch', color: AppColors.rankMonarch, rewardTitle: 'Shadow Monarch'),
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
