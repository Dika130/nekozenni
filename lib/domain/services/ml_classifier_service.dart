import 'dart:math' as math;

import '../models/category_model.dart';
import '../models/ml_prediction.dart';
import '../models/transaction_model.dart';

class MlTokenWeight {
  const MlTokenWeight({
    required this.token,
    required this.categoryId,
    required this.txType,
    required this.frequency,
  });

  final String token;
  final int categoryId;
  final TransactionType txType;
  final int frequency;

  Map<String, dynamic> toMap() => {
        'token': token,
        'category_id': categoryId,
        'tx_type': txType.dbValue,
        'frequency': frequency,
      };

  factory MlTokenWeight.fromMap(Map<String, dynamic> map) {
    return MlTokenWeight(
      token: map['token'] as String,
      categoryId: map['category_id'] as int,
      txType: TransactionType.fromString((map['tx_type'] as String?) ?? 'expense'),
      frequency: (map['frequency'] as int?) ?? 1,
    );
  }
}

/// On-device Multinomial Naive Bayes + TF-IDF weighted text classifier
/// tailored for Indonesian personal finance notes with adaptive self-learning.
class MlClassifierService {
  static const Map<String, String> _indonesianSlankMap = {
    'mkn': 'makan',
    'mnm': 'minum',
    'ngopi': 'kopi',
    'bnsin': 'bensin',
    'ojol': 'gojek',
    'grb': 'grab',
    'tf': 'transfer',
    'plsa': 'pulsa',
    'listrk': 'listrik',
    'kosan': 'kos',
    'kost': 'kos',
    'blnja': 'belanja',
    'jajan': 'snack',
    'prkir': 'parkir',
    'byr': 'bayar',
    'tagihn': 'tagihan',
    'gajian': 'gaji',
    'prjkt': 'freelance',
    'projek': 'freelance',
    'proyek': 'freelance',
  };

  static const Set<String> _stopWords = {
    'di',
    'ke',
    'dari',
    'yang',
    'dan',
    'atau',
    'untuk',
    'buat',
    'sama',
    'dengan',
    'pada',
    'hari',
    'ini',
    'tadi',
    'kemarin',
    'beli',
    'bayar',
    'uang',
    'rp',
    'idr',
  };

  // categoryId -> {token -> weight}
  final Map<int, Map<String, double>> _categoryTokenWeights = {};
  final Map<int, double> _categoryTotalWeight = {};
  final Set<String> _vocabulary = {};
  int _trainedSamplesCount = 0;

  int get vocabularySize => _vocabulary.length;
  int get trainedSamplesCount => _trainedSamplesCount;

  /// Resets and initializes the model from default keywords + persisted adaptive weights.
  void loadModel({
    required List<ExpenseCategory> categories,
    required List<MlTokenWeight> persistedWeights,
    required List<TransactionItem> historicalTransactions,
  }) {
    _categoryTokenWeights.clear();
    _categoryTotalWeight.clear();
    _vocabulary.clear();
    _trainedSamplesCount = 0;

    // 1. Seed from each category's name and configured ML keywords
    for (final cat in categories) {
      _addTokens(cat.id, tokenize(cat.name), weight: 2.5);
      for (final kw in cat.mlKeywords) {
        _addTokens(cat.id, tokenize(kw), weight: 3.0);
      }
    }

    // 2. Apply persisted adaptive weights (user corrections & training)
    for (final w in persistedWeights) {
      _addTokens(w.categoryId, [w.token], weight: w.frequency.toDouble() * 2.0);
      _trainedSamplesCount += w.frequency;
    }

    // 3. Reinforce from historical user transactions
    for (final tx in historicalTransactions) {
      final tokens = tokenize(tx.note);
      if (tokens.isNotEmpty) {
        _addTokens(tx.categoryId, tokens, weight: 1.8);
        _trainedSamplesCount++;
      }
    }
  }

  /// Tokenizes Indonesian financial text into normalized unigrams + bigrams.
  List<String> tokenize(String rawText) {
    final cleaned = rawText
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleaned.isEmpty) return const [];

    final words = cleaned
        .split(' ')
        .map((w) => _indonesianSlankMap[w] ?? w)
        .where((w) => w.length >= 2 && !_stopWords.contains(w))
        .toList();

    final result = <String>[...words];

    // Add word bigrams for higher precision phrases (e.g., "kopi_kenangan", "token_listrik")
    for (var i = 0; i < words.length - 1; i++) {
      result.add('${words[i]}_${words[i + 1]}');
    }

    return result;
  }

  void _addTokens(int categoryId, List<String> tokens, {double weight = 1.0}) {
    final bucket = _categoryTokenWeights.putIfAbsent(categoryId, () => {});
    for (final token in tokens) {
      bucket[token] = (bucket[token] ?? 0.0) + weight;
      _categoryTotalWeight[categoryId] =
          (_categoryTotalWeight[categoryId] ?? 0.0) + weight;
      _vocabulary.add(token);
    }
  }

  /// Incremental online learning: updates weights immediately when the user saves or corrects a transaction.
  List<MlTokenWeight> trainOnSample({
    required String note,
    required int categoryId,
    required TransactionType txType,
    double weightMultiplier = 2.0,
  }) {
    final tokens = tokenize(note);
    if (tokens.isEmpty) return const [];
    _addTokens(categoryId, tokens, weight: weightMultiplier);
    _trainedSamplesCount++;
    return tokens
        .toSet()
        .map(
          (t) => MlTokenWeight(
            token: t,
            categoryId: categoryId,
            txType: txType,
            frequency: 1,
          ),
        )
        .toList();
  }

  /// Predicts the most probable category and transaction type using Laplace-smoothed
  /// Multinomial Naive Bayes with IDF weighting.
  MlPrediction? predict({
    required String note,
    required List<ExpenseCategory> categories,
    TransactionType? preferredType,
  }) {
    final tokens = tokenize(note);
    if (tokens.isEmpty || categories.isEmpty) return null;

    final vocabCount = math.max(_vocabulary.length, 1);
    final totalCategories = math.max(categories.length, 1);

    // Precompute document frequency (how many categories contain each token) for IDF boost
    final tokenDocFreq = <String, int>{};
    for (final t in tokens.toSet()) {
      var df = 0;
      for (final cat in categories) {
        final weights = _categoryTokenWeights[cat.id];
        if (weights != null && (weights[t] ?? 0) > 0) {
          df++;
        }
      }
      tokenDocFreq[t] = df;
    }

    final logScores = <int, double>{};
    final matchedByCat = <int, List<String>>{};
    var anyMatch = false;

    for (final cat in categories) {
      final weights = _categoryTokenWeights[cat.id] ?? const {};
      final totalW = _categoryTotalWeight[cat.id] ?? 0.0;
      final matched = <String>[];

      // Slight prior boost for preferredType unless strong signal says otherwise
      var logProb = (preferredType != null && cat.type == preferredType) ? 0.15 : 0.0;

      for (final token in tokens) {
        final directW = weights[token] ?? 0.0;
        var effectiveW = directW;

        // Prefix/fuzzy fallback for partial typing (e.g. "spotif" matches "spotify")
        if (effectiveW == 0.0 && token.length >= 3) {
          for (final entry in weights.entries) {
            if (entry.key.startsWith(token) || token.startsWith(entry.key)) {
              effectiveW = math.max(effectiveW, entry.value * 0.65);
            }
          }
        }

        if (effectiveW > 0) {
          matched.add(token);
          anyMatch = true;
        }

        final df = tokenDocFreq[token] ?? 0;
        final idf = 1.0 + math.log((totalCategories + 1) / (df + 1));
        final likelihood = (effectiveW * idf + 0.15) / (totalW + 0.15 * vocabCount);
        logProb += math.log(likelihood);
      }

      logScores[cat.id] = logProb;
      matchedByCat[cat.id] = matched.toSet().toList();
    }

    if (!anyMatch) return null;

    // Softmax normalization over log scores for calibrated confidence
    final maxLog = logScores.values.reduce(math.max);
    final expScores = <int, double>{};
    var sumExp = 0.0;
    for (final entry in logScores.entries) {
      final e = math.exp(entry.value - maxLog);
      expScores[entry.key] = e;
      sumExp += e;
    }

    ExpenseCategory? bestCat;
    var bestConf = -1.0;

    for (final cat in categories) {
      final conf = (expScores[cat.id] ?? 0.0) / (sumExp == 0 ? 1.0 : sumExp);
      if (conf > bestConf) {
        bestConf = conf;
        bestCat = cat;
      }
    }

    if (bestCat == null || bestConf < 0.25) return null;

    return MlPrediction(
      categoryId: bestCat.id,
      categoryName: bestCat.name,
      predictedType: bestCat.type,
      confidence: bestConf.clamp(0.0, 0.99),
      matchedTokens: matchedByCat[bestCat.id] ?? const [],
    );
  }

  /// Forecasts end-of-month spending and detects category spending anomalies.
  SpendingForecast computeForecast({
    required List<TransactionItem> allTransactions,
    required List<ExpenseCategory> categories,
    required DateTime targetMonth,
    required double monthlyBudgetLimit,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final daysInMonth = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
    final isCurrentMonth =
        targetMonth.year == now.year && targetMonth.month == now.month;
    final elapsedDays = isCurrentMonth ? math.max(now.day, 1) : daysInMonth;

    final monthExpenses = allTransactions.where(
      (tx) =>
          tx.type == TransactionType.expense &&
          tx.transactionDate.year == targetMonth.year &&
          tx.transactionDate.month == targetMonth.month,
    );

    final currentTotal = monthExpenses.fold<double>(0, (sum, tx) => sum + tx.amount);
    final dailyAvg = currentTotal / elapsedDays;

    // Weighted projection: blends overall daily average with recent 7-day pace when available
    double projected = dailyAvg * daysInMonth;
    if (isCurrentMonth && elapsedDays >= 4) {
      final recentStart = DateTime(now.year, now.month, math.max(1, now.day - 6));
      final recentWindowDays = now.day - recentStart.day + 1;
      final recentTotal = monthExpenses
          .where((tx) => !tx.transactionDate.isBefore(recentStart))
          .fold<double>(0, (sum, tx) => sum + tx.amount);
      final recentDaily = recentTotal / math.max(recentWindowDays, 1);
      final remainingDays = math.max(0, daysInMonth - elapsedDays);
      final blendedDaily = (dailyAvg * 0.6) + (recentDaily * 0.4);
      projected = currentTotal + (blendedDaily * remainingDays);
    }

    // Category anomaly detection comparing targetMonth against previous 3 months average
    final catMap = {for (final c in categories) c.id: c};
    final currentByCat = <int, double>{};
    for (final tx in monthExpenses) {
      currentByCat[tx.categoryId] = (currentByCat[tx.categoryId] ?? 0) + tx.amount;
    }

    final prevMonthsTotals = <int, Map<String, double>>{};
    for (final tx in allTransactions) {
      if (tx.type != TransactionType.expense) continue;
      final isBeforeTarget = tx.transactionDate.year < targetMonth.year ||
          (tx.transactionDate.year == targetMonth.year &&
              tx.transactionDate.month < targetMonth.month);
      if (!isBeforeTarget) continue;

      final monthDiff = (targetMonth.year - tx.transactionDate.year) * 12 +
          (targetMonth.month - tx.transactionDate.month);
      if (monthDiff >= 1 && monthDiff <= 3) {
        final key = '${tx.transactionDate.year}-${tx.transactionDate.month}';
        final map = prevMonthsTotals.putIfAbsent(tx.categoryId, () => {});
        map[key] = (map[key] ?? 0) + tx.amount;
      }
    }

    final anomalies = <CategoryAnomaly>[];
    for (final entry in currentByCat.entries) {
      final hist = prevMonthsTotals[entry.key];
      if (hist == null || hist.isEmpty) continue;
      final avg = hist.values.reduce((a, b) => a + b) / hist.length;
      if (avg > 0 && entry.value > avg * 1.25) {
        final pct = ((entry.value - avg) / avg) * 100;
        anomalies.add(
          CategoryAnomaly(
            categoryId: entry.key,
            categoryName: catMap[entry.key]?.name ?? 'Lainnya',
            currentAmount: entry.value,
            averageAmount: avg,
            increasePercent: pct,
          ),
        );
      }
    }
    anomalies.sort((a, b) => b.increasePercent.compareTo(a.increasePercent));

    final willExceed = monthlyBudgetLimit > 0 && projected > monthlyBudgetLimit;
    final delta = projected - monthlyBudgetLimit;

    return SpendingForecast(
      currentMonthExpense: currentTotal,
      projectedMonthEndExpense: projected,
      dailyAverageExpense: dailyAvg,
      willExceedBudget: willExceed,
      projectedDeltaVsBudget: delta,
      anomalies: anomalies,
    );
  }
}
