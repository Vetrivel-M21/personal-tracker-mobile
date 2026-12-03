import 'dart:math' as math;
import 'package:flutter/material.dart';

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
  AscensionTier(from: 1, to: 9, rank: 'E', name: 'Awakening', color: Color(0xFF22D3EE), rewardTitle: 'Awakened'),
  AscensionTier(from: 10, to: 19, rank: 'D', name: 'Initiate', color: Color(0xFF34D399), rewardTitle: 'E-Rank Initiate'),
  AscensionTier(from: 20, to: 29, rank: 'C', name: 'Vanguard', color: Color(0xFF60A5FA), rewardTitle: 'Vanguard'),
  AscensionTier(from: 30, to: 39, rank: 'B', name: 'Elite', color: Color(0xFFA78BFA), rewardTitle: 'Elite'),
  AscensionTier(from: 40, to: 49, rank: 'A', name: 'Champion', color: Color(0xFFF472B6), rewardTitle: 'Champion'),
  AscensionTier(from: 50, to: 59, rank: 'S', name: 'Paragon', color: Color(0xFFFBBF24), rewardTitle: 'Paragon'),
  AscensionTier(from: 60, to: 69, rank: 'SS', name: 'Titan', color: Color(0xFFFB923C), rewardTitle: 'Titan'),
  AscensionTier(from: 70, to: 79, rank: 'SSS', name: 'Legend', color: Color(0xFFF87171), rewardTitle: 'Legend'),
  AscensionTier(from: 80, to: 89, rank: 'Apex', name: 'Apex', color: Color(0xFFC084FC), rewardTitle: 'Apex'),
  AscensionTier(from: 90, to: 98, rank: 'Mythic', name: 'Mythic', color: Color(0xFF38BDF8), rewardTitle: 'Mythic'),
  AscensionTier(from: 99, to: 99, rank: 'Ascended', name: 'Ascended', color: Color(0xFFFDE047), rewardTitle: 'Ascended'),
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
