import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nekozeni/data/seed/default_data.dart';
import 'package:nekozeni/data/services/excel_export_service.dart';
import 'package:nekozeni/data/services/local_storage_service.dart';
import 'package:nekozeni/domain/models/category_model.dart';
import 'package:nekozeni/domain/models/rank_status.dart';
import 'package:nekozeni/domain/models/transaction_model.dart';
import 'package:nekozeni/domain/models/user_settings_model.dart';
import 'package:nekozeni/domain/services/ml_classifier_service.dart';
import 'package:nekozeni/domain/services/rank_streak_service.dart';
import 'package:nekozeni/ui/state/nekozeni_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('On-Device ML Classifier', () {
    late MlClassifierService ml;
    late List<ExpenseCategory> categories;

    setUp(() {
      ml = MlClassifierService();
      categories = NekoDefaultData.defaultCategories();
      ml.loadModel(
        categories: categories,
        persistedWeights: const [],
        historicalTransactions: const [],
      );
    });

    test('classifies Indonesian expense notes accurately', () {
      final coffee = ml.predict(note: 'Kopi Kenangan siang', categories: categories);
      expect(coffee, isNotNull);
      expect(coffee!.categoryName, 'Makan & Minum');
      expect(coffee.predictedType, TransactionType.expense);

      final ride = ml.predict(note: 'Naik ojol ke kantor', categories: categories);
      expect(ride, isNotNull);
      expect(ride!.categoryName, 'Transportasi');

      final sub = ml.predict(note: 'Perpanjang Spotify Premium', categories: categories);
      expect(sub, isNotNull);
      expect(sub!.categoryName, 'Langganan Digital');
    });

    test('detects income notes automatically', () {
      final salary = ml.predict(note: 'Gaji bulanan kantor', categories: categories);
      expect(salary, isNotNull);
      expect(salary!.predictedType, TransactionType.income);
      expect(salary.categoryName, 'Gaji');
    });

    test('adapts via self-learning for custom user categories', () {
      final customCat = ExpenseCategory(
        id: 99,
        name: 'Kucing Peliharaan',
        type: TransactionType.expense,
        iconKey: 'pet',
        colorHex: '#FF7A00',
        mlKeywords: const ['whiskas', 'pasir kucing', 'petshop'],
        createdAt: DateTime(2026, 12, 1),
      );
      final updatedCategories = [...categories, customCat];
      ml.loadModel(
        categories: updatedCategories,
        persistedWeights: const [],
        historicalTransactions: const [],
      );

      final pred = ml.predict(note: 'Beli whiskas di petshop', categories: updatedCategories);
      expect(pred, isNotNull);
      expect(pred!.categoryId, 99);

      // Train on brand-new unseen word ("royal canin")
      ml.trainOnSample(
        note: 'Royal Canin salmon',
        categoryId: 99,
        txType: TransactionType.expense,
        weightMultiplier: 4.0,
      );
      final learnedPred =
          ml.predict(note: 'Royal Canin', categories: updatedCategories);
      expect(learnedPred, isNotNull);
      expect(learnedPred!.categoryId, 99);
    });

    test('computes monthly spending forecast and detects category anomaly', () {
      final now = DateTime(2026, 12, 15);
      final txs = [
        // Historical average for Makan & Minum = Rp 200.000/month
        TransactionItem(
          id: 1,
          type: TransactionType.expense,
          amount: 200000,
          categoryId: 1,
          note: 'Makan bulan Oktober',
          transactionDate: DateTime(2026, 10, 10),
          createdAt: now,
        ),
        TransactionItem(
          id: 2,
          type: TransactionType.expense,
          amount: 200000,
          categoryId: 1,
          note: 'Makan bulan November',
          transactionDate: DateTime(2026, 11, 10),
          createdAt: now,
        ),
        // December spike: Rp 500.000 (+150% vs average)
        TransactionItem(
          id: 3,
          type: TransactionType.expense,
          amount: 500000,
          categoryId: 1,
          note: 'Makan bulan Desember',
          transactionDate: DateTime(2026, 12, 10),
          createdAt: now,
        ),
      ];

      final forecast = ml.computeForecast(
        allTransactions: txs,
        categories: categories,
        targetMonth: DateTime(2026, 12),
        monthlyBudgetLimit: 1000000,
        nowOverride: now,
      );

      expect(forecast.currentMonthExpense, 500000);
      expect(forecast.anomalies, isNotEmpty);
      expect(forecast.anomalies.first.categoryName, 'Makan & Minum');
      expect(forecast.anomalies.first.increasePercent, closeTo(150, 0.1));
    });
  });

  group('Cyber-Neko Rank & Daily Streak', () {
    final service = RankStreakService();

    test('assigns correct S/A/B/C/D rank tiers', () {
      expect(
        service
            .evaluateMonthlyRank(monthlyExpense: 1500000, monthlyBudgetLimit: 3000000)
            .tier,
        NekoRankTier.s,
      );
      expect(
        service
            .evaluateMonthlyRank(monthlyExpense: 2100000, monthlyBudgetLimit: 3000000)
            .tier,
        NekoRankTier.a,
      );
      expect(
        service
            .evaluateMonthlyRank(monthlyExpense: 2550000, monthlyBudgetLimit: 3000000)
            .tier,
        NekoRankTier.b,
      );
      expect(
        service
            .evaluateMonthlyRank(monthlyExpense: 2900000, monthlyBudgetLimit: 3000000)
            .tier,
        NekoRankTier.c,
      );
      expect(
        service
            .evaluateMonthlyRank(monthlyExpense: 3500000, monthlyBudgetLimit: 3000000)
            .tier,
        NekoRankTier.d,
      );
    });

    test('computes streak combining transactions and Zero-Spend Day check-ins', () {
      final now = DateTime(2026, 12, 18);
      final txs = [
        TransactionItem(
          id: 1,
          type: TransactionType.expense,
          amount: 25000,
          categoryId: 1,
          note: 'Kopi',
          transactionDate: DateTime(2026, 12, 16),
          createdAt: now,
        ),
        TransactionItem(
          id: 2,
          type: TransactionType.expense,
          amount: 30000,
          categoryId: 1,
          note: 'Makan siang',
          transactionDate: DateTime(2026, 12, 17),
          createdAt: now,
        ),
      ];

      final settings = UserSettings(
        zeroSpendDates: [UserSettings.formatDateKey(now)],
      );

      final summary = service.computeStreak(
        transactions: txs,
        settings: settings,
        nowOverride: now,
      );

      expect(summary.currentStreak, 3);
      expect(summary.loggedToday, isTrue);
      expect(summary.zeroSpendToday, isTrue);
    });
  });

  group('Excel Export (.xlsx)', () {
    test('generates valid 3-sheet Excel workbook', () {
      final exporter = ExcelExportService();
      final categories = NekoDefaultData.defaultCategories();
      final txs = NekoDefaultData.starterTransactions();
      final bills = NekoDefaultData.starterBills();
      final rank = RankStreakService().evaluateMonthlyRank(
        monthlyExpense: 768000,
        monthlyBudgetLimit: 3000000,
      );

      final bytes = exporter.generateWorkbookBytes(
        periodLabel: 'Desember 2026',
        transactions: txs,
        categories: categories,
        bills: bills,
        rank: rank,
        monthlyBudgetLimit: 3000000,
      );

      expect(bytes, isNotEmpty);
      final decoded = Excel.decodeBytes(bytes);
      expect(decoded.tables.keys, containsAll(['Ringkasan', 'Detail Transaksi', 'Tagihan Rutin']));
      expect(decoded.tables['Detail Transaksi']!.maxRows, txs.length + 1);
      expect(decoded.tables['Tagihan Rutin']!.maxRows, bills.length + 1);
    });
  });

  group('Delete Category & Delete Transaction', () {
    test('deletes default & custom categories safely and reassigns transactions',
        () async {
      SharedPreferences.setMockInitialValues({});
      final controller = NekoZeniController(
        storage: LocalStorageService(forceMemoryOrPrefs: true),
      );
      await controller.init();

      final initialCatCount = controller.categories.length;
      // Delete a default expense category (id=1, Makan & Minum)
      final deleted = await controller.deleteCategory(1);
      expect(deleted, isTrue);
      expect(controller.categories.length, initialCatCount - 1);
      expect(controller.categoryById(1), isNull);
      // Transactions previously in category 1 should be safely reassigned
      expect(controller.transactions.where((t) => t.categoryId == 1), isEmpty);

      // Delete income & expense transactions and verify balance updates + Undo restore
      final beforeBalance = controller.totalBalance;
      final firstTx = controller.transactions.first;
      final removed = await controller.deleteTransaction(firstTx.id);
      expect(removed, isNotNull);
      expect(controller.totalBalance, isNot(beforeBalance));

      await controller.restoreTransaction(removed!);
      expect(controller.totalBalance, beforeBalance);
    });
  });
}
