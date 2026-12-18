class UserSettings {
  const UserSettings({
    this.monthlyBudgetLimit = 3000000,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.lastLoggedDate,
    this.zeroSpendDates = const [],
  });

  final double monthlyBudgetLimit;
  final int currentStreak;
  final int bestStreak;
  final String? lastLoggedDate; // YYYY-MM-DD
  final List<String> zeroSpendDates; // list of YYYY-MM-DD

  bool isZeroSpendToday([DateTime? now]) {
    final key = formatDateKey(now ?? DateTime.now());
    return zeroSpendDates.contains(key);
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  UserSettings copyWith({
    double? monthlyBudgetLimit,
    int? currentStreak,
    int? bestStreak,
    String? lastLoggedDate,
    List<String>? zeroSpendDates,
  }) {
    return UserSettings(
      monthlyBudgetLimit: monthlyBudgetLimit ?? this.monthlyBudgetLimit,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      lastLoggedDate: lastLoggedDate ?? this.lastLoggedDate,
      zeroSpendDates: zeroSpendDates ?? this.zeroSpendDates,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': 1,
      'monthly_budget_limit': monthlyBudgetLimit,
      'current_streak': currentStreak,
      'best_streak': bestStreak,
      'last_logged_date': lastLoggedDate,
      'zero_spend_dates': zeroSpendDates.join(','),
    };
  }

  factory UserSettings.fromMap(Map<String, dynamic> map) {
    final rawZero = (map['zero_spend_dates'] as String?) ?? '';
    return UserSettings(
      monthlyBudgetLimit: (map['monthly_budget_limit'] as num?)?.toDouble() ?? 3000000,
      currentStreak: (map['current_streak'] as int?) ?? 0,
      bestStreak: (map['best_streak'] as int?) ?? 0,
      lastLoggedDate: map['last_logged_date'] as String?,
      zeroSpendDates: rawZero
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
    );
  }
}
