enum NekoRankTier {
  s,
  a,
  b,
  c,
  d;

  String get code => name.toUpperCase();
}

class CyberNekoRank {
  const CyberNekoRank({
    required this.tier,
    required this.title,
    required this.nekoMessage,
    required this.usageRatio,
    required this.remainingBudget,
  });

  final NekoRankTier tier;
  final String title;
  final String nekoMessage;
  final double usageRatio; // e.g., 0.55 means 55% of monthly budget used
  final double remainingBudget;

  int get usagePercent => (usageRatio * 100).round();
}

class StreakSummary {
  const StreakSummary({
    required this.currentStreak,
    required this.bestStreak,
    required this.loggedToday,
    required this.zeroSpendToday,
    required this.lastSevenDaysActive,
    required this.nextMilestone,
  });

  final int currentStreak;
  final int bestStreak;
  final bool loggedToday;
  final bool zeroSpendToday;
  final List<bool> lastSevenDaysActive; // index 0 = 6 days ago, index 6 = today
  final int nextMilestone;
}
