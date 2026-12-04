class LevelUpEvent {
  final int oldLevel;
  final int newLevel;
  final String oldRank;
  final String newRank;
  final int xpGained;
  final Map<String, int>? statGains;
  final String? unlockedTitle;

  const LevelUpEvent({
    required this.oldLevel,
    required this.newLevel,
    required this.oldRank,
    required this.newRank,
    required this.xpGained,
    this.statGains,
    this.unlockedTitle,
  });

  bool get isRankUp => oldRank != newRank;

  Map<String, int> get nonZeroStatGains {
    final gains = statGains;
    if (gains == null || gains.isEmpty) return const {};
    return Map.fromEntries(gains.entries.where((e) => e.value > 0));
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LevelUpEvent &&
        other.oldLevel == oldLevel &&
        other.newLevel == newLevel &&
        other.oldRank == oldRank &&
        other.newRank == newRank &&
        other.xpGained == xpGained &&
        other.unlockedTitle == unlockedTitle;
  }

  @override
  int get hashCode => Object.hash(
        oldLevel,
        newLevel,
        oldRank,
        newRank,
        xpGained,
        unlockedTitle,
      );
}

