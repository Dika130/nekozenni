import '../models/rank_status.dart';
import '../models/transaction_model.dart';
import '../models/user_settings_model.dart';

class RankStreakService {
  /// Calculates monthly Cyber-Neko Rank (S / A / B / C / D) based on budget usage ratio.
  CyberNekoRank evaluateMonthlyRank({
    required double monthlyExpense,
    required double monthlyBudgetLimit,
  }) {
    final safeBudget = monthlyBudgetLimit <= 0 ? 1.0 : monthlyBudgetLimit;
    final ratio = monthlyExpense / safeBudget;
    final remaining = monthlyBudgetLimit - monthlyExpense;

    if (ratio <= 0.60) {
      return CyberNekoRank(
        tier: NekoRankTier.s,
        title: 'Apex Neko Saver',
        nekoMessage:
            'Efisiensi maksimal! Budget bulan ini sangat aman, pertahankan Rank S, Master~',
        usageRatio: ratio,
        remainingBudget: remaining,
      );
    }
    if (ratio <= 0.75) {
      return CyberNekoRank(
        tier: NekoRankTier.a,
        title: 'Tactical Strategist',
        nekoMessage:
            'Kontrol arus kas sangat rapi! Sedikit lagi tetap terkunci di zona elit~',
        usageRatio: ratio,
        remainingBudget: remaining,
      );
    }
    if (ratio <= 0.90) {
      return CyberNekoRank(
        tier: NekoRankTier.b,
        title: 'Street Runner',
        nekoMessage:
            'Meow... energi budget sudah terpakai lebih dari 75%. Mulai rem jajan impulsif ya!',
        usageRatio: ratio,
        remainingBudget: remaining,
      );
    }
    if (ratio <= 1.0) {
      return CyberNekoRank(
        tier: NekoRankTier.c,
        title: 'Impulse Cat',
        nekoMessage:
            'Awas! Garis batas budget sudah di depan mata. Aktifkan mode hemat sekarang!',
        usageRatio: ratio,
        remainingBudget: remaining,
      );
    }
    return CyberNekoRank(
      tier: NekoRankTier.d,
      title: 'Overload Mode',
      nekoMessage:
          'ALERT! Pengeluaran melewati batas bulanan. Saatnya evaluasi kategori terbesar!',
      usageRatio: ratio,
      remainingBudget: remaining,
    );
  }

  /// Computes Daily Logging Streak from transaction dates + explicit Zero-Spend Day check-ins.
  StreakSummary computeStreak({
    required List<TransactionItem> transactions,
    required UserSettings settings,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final activeDateKeys = <String>{
      ...settings.zeroSpendDates,
      for (final tx in transactions) UserSettings.formatDateKey(tx.transactionDate),
    };

    final todayKey = UserSettings.formatDateKey(today);
    final yesterdayKey =
        UserSettings.formatDateKey(today.subtract(const Duration(days: 1)));

    final loggedToday = activeDateKeys.contains(todayKey);
    final zeroSpendToday = settings.zeroSpendDates.contains(todayKey);

    // Count consecutive days ending at today (if logged today) or yesterday (grace until end of day)
    var currentStreak = 0;
    DateTime? cursor;
    if (loggedToday) {
      cursor = today;
    } else if (activeDateKeys.contains(yesterdayKey)) {
      cursor = today.subtract(const Duration(days: 1));
    }

    if (cursor != null) {
      while (activeDateKeys.contains(UserSettings.formatDateKey(cursor!))) {
        currentStreak++;
        cursor = cursor.subtract(const Duration(days: 1));
      }
    }

    // Compute historical best streak across all active dates
    var computedBest = settings.bestStreak;
    if (currentStreak > computedBest) {
      computedBest = currentStreak;
    }
    if (activeDateKeys.isNotEmpty) {
      final sortedDates = activeDateKeys
          .map(DateTime.tryParse)
          .whereType<DateTime>()
          .map((d) => DateTime(d.year, d.month, d.day))
          .toSet()
          .toList()
        ..sort();
      var run = 1;
      for (var i = 1; i < sortedDates.length; i++) {
        if (sortedDates[i].difference(sortedDates[i - 1]).inDays == 1) {
          run++;
        } else {
          if (run > computedBest) computedBest = run;
          run = 1;
        }
      }
      if (run > computedBest) computedBest = run;
    }

    final lastSeven = List<bool>.generate(7, (idx) {
      final day = today.subtract(Duration(days: 6 - idx));
      return activeDateKeys.contains(UserSettings.formatDateKey(day));
    });

    final milestones = [7, 14, 30, 60, 100, 365];
    final nextMilestone = milestones.firstWhere(
      (m) => m > currentStreak,
      orElse: () => currentStreak + 30,
    );

    return StreakSummary(
      currentStreak: currentStreak,
      bestStreak: computedBest,
      loggedToday: loggedToday,
      zeroSpendToday: zeroSpendToday,
      lastSevenDaysActive: lastSeven,
      nextMilestone: nextMilestone,
    );
  }
}
