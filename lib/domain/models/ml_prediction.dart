import 'category_model.dart';

class MlPrediction {
  const MlPrediction({
    required this.categoryId,
    required this.categoryName,
    required this.predictedType,
    required this.confidence,
    required this.matchedTokens,
  });

  final int categoryId;
  final String categoryName;
  final TransactionType predictedType;
  final double confidence; // 0.0 - 1.0
  final List<String> matchedTokens;

  int get confidencePercent => (confidence * 100).round().clamp(1, 99);
}

class CategoryAnomaly {
  const CategoryAnomaly({
    required this.categoryId,
    required this.categoryName,
    required this.currentAmount,
    required this.averageAmount,
    required this.increasePercent,
  });

  final int categoryId;
  final String categoryName;
  final double currentAmount;
  final double averageAmount;
  final double increasePercent;
}

class SpendingForecast {
  const SpendingForecast({
    required this.currentMonthExpense,
    required this.projectedMonthEndExpense,
    required this.dailyAverageExpense,
    required this.willExceedBudget,
    required this.projectedDeltaVsBudget,
    required this.anomalies,
  });

  final double currentMonthExpense;
  final double projectedMonthEndExpense;
  final double dailyAverageExpense;
  final bool willExceedBudget;
  final double projectedDeltaVsBudget;
  final List<CategoryAnomaly> anomalies;
}
