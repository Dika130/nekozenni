import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/services/excel_export_service.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/notification_service.dart';
import '../../domain/models/category_model.dart';
import '../../domain/models/ml_prediction.dart';
import '../../domain/models/rank_status.dart';
import '../../domain/models/recurring_bill_model.dart';
import '../../domain/models/transaction_model.dart';
import '../../domain/models/user_settings_model.dart';
import '../../domain/services/ml_classifier_service.dart';
import '../../domain/services/rank_streak_service.dart';
import '../core/utils/formatters.dart';

class NekoZeniController extends ChangeNotifier {
  NekoZeniController({
    LocalStorageService? storage,
    MlClassifierService? mlClassifier,
    RankStreakService? rankStreakService,
    ExcelExportService? excelExportService,
    NekoNotificationService? notificationService,
  })  : _storage = storage ?? LocalStorageService(),
        _mlClassifier = mlClassifier ?? MlClassifierService(),
        _rankStreakService = rankStreakService ?? RankStreakService(),
        _excelExportService = excelExportService ?? ExcelExportService(),
        _notificationService =
            notificationService ?? NekoNotificationService.instance;

  final LocalStorageService _storage;
  final MlClassifierService _mlClassifier;
  final RankStreakService _rankStreakService;
  final ExcelExportService _excelExportService;
  final NekoNotificationService _notificationService;

  StreamSubscription<int>? _notifPaidSub;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  List<ExpenseCategory> _categories = [];
  List<ExpenseCategory> get categories => List.unmodifiable(_categories);

  List<TransactionItem> _transactions = [];
  List<TransactionItem> get transactions => List.unmodifiable(_transactions);

  List<RecurringBill> _bills = [];
  List<RecurringBill> get bills => List.unmodifiable(_bills);

  List<MlTokenWeight> _mlWeights = [];
  List<MlTokenWeight> get mlWeights => List.unmodifiable(_mlWeights);

  UserSettings _settings = const UserSettings();
  UserSettings get settings => _settings;

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime get selectedMonth => _selectedMonth;

  int get mlVocabularySize => _mlClassifier.vocabularySize;
  int get mlTrainedSamples => _mlClassifier.trainedSamplesCount;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    await _notificationService.initialize();
    _notifPaidSub ??= _notificationService.markPaidActionStream.listen((billId) {
      markBillAsPaid(billId);
    });

    final snapshot = await _storage.loadAll();
    _categories = [...snapshot.categories];
    _transactions = [...snapshot.transactions]
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    _bills = [...snapshot.bills]
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    _mlWeights = [...snapshot.mlWeights];
    _settings = snapshot.settings;

    _rebuildMlModel();
    _syncStreakState();

    // Schedule native reminders for active bills
    for (final bill in _bills.where((b) => b.isActive)) {
      unawaited(_notificationService.scheduleBillReminders(bill));
    }

    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _notifPaidSub?.cancel();
    super.dispose();
  }

  void _rebuildMlModel() {
    _mlClassifier.loadModel(
      categories: _categories,
      persistedWeights: _mlWeights,
      historicalTransactions: _transactions,
    );
  }

  void _syncStreakState() {
    final streak = _rankStreakService.computeStreak(
      transactions: _transactions,
      settings: _settings,
    );
    _settings = _settings.copyWith(
      currentStreak: streak.currentStreak,
      bestStreak: streak.bestStreak,
    );
  }

  Future<void> _persist() async {
    await _storage.saveAll(
      StorageSnapshot(
        categories: _categories,
        transactions: _transactions,
        bills: _bills,
        mlWeights: _mlWeights,
        settings: _settings,
      ),
    );
  }

  // ===== COMPUTED FINANCIAL METRICS =====

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  void shiftSelectedMonth(int deltaMonths) {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + deltaMonths);
    notifyListeners();
  }

  List<TransactionItem> transactionsForMonth(DateTime month) {
    return _transactions
        .where(
          (tx) =>
              tx.transactionDate.year == month.year &&
              tx.transactionDate.month == month.month,
        )
        .toList();
  }

  List<TransactionItem> get currentMonthTransactions =>
      transactionsForMonth(DateTime.now());

  double get totalBalance {
    var balance = 0.0;
    for (final tx in _transactions) {
      balance += tx.type == TransactionType.income ? tx.amount : -tx.amount;
    }
    return balance;
  }

  double incomeForMonth(DateTime month) => transactionsForMonth(month)
      .where((t) => t.type == TransactionType.income)
      .fold<double>(0, (sum, t) => sum + t.amount);

  double expenseForMonth(DateTime month) => transactionsForMonth(month)
      .where((t) => t.type == TransactionType.expense)
      .fold<double>(0, (sum, t) => sum + t.amount);

  double get currentMonthIncome => incomeForMonth(DateTime.now());
  double get currentMonthExpense => expenseForMonth(DateTime.now());

  CyberNekoRank get currentRank => _rankStreakService.evaluateMonthlyRank(
        monthlyExpense: currentMonthExpense,
        monthlyBudgetLimit: _settings.monthlyBudgetLimit,
      );

  CyberNekoRank rankForMonth(DateTime month) => _rankStreakService.evaluateMonthlyRank(
        monthlyExpense: expenseForMonth(month),
        monthlyBudgetLimit: _settings.monthlyBudgetLimit,
      );

  StreakSummary get streakSummary => _rankStreakService.computeStreak(
        transactions: _transactions,
        settings: _settings,
      );

  SpendingForecast forecastForMonth(DateTime month) =>
      _mlClassifier.computeForecast(
        allTransactions: _transactions,
        categories: _categories,
        targetMonth: month,
        monthlyBudgetLimit: _settings.monthlyBudgetLimit,
      );

  ExpenseCategory? categoryById(int id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<ExpenseCategory> categoriesByType(TransactionType type) =>
      _categories.where((c) => c.type == type).toList();

  List<RecurringBill> get upcomingUrgentBills {
    return _bills.where((b) => b.isActive && b.daysUntilDue() <= 3).toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
  }

  // ===== MACHINE LEARNING CLASSIFICATION =====

  MlPrediction? predictCategory(String note, {TransactionType? preferredType}) {
    return _mlClassifier.predict(
      note: note,
      categories: _categories,
      preferredType: preferredType,
    );
  }

  void _recordMlLearning({
    required String note,
    required int categoryId,
    required TransactionType txType,
    double weightMultiplier = 2.0,
  }) {
    final learned = _mlClassifier.trainOnSample(
      note: note,
      categoryId: categoryId,
      txType: txType,
      weightMultiplier: weightMultiplier,
    );
    if (learned.isEmpty) return;

    for (final item in learned) {
      final idx = _mlWeights.indexWhere(
        (w) =>
            w.token == item.token &&
            w.categoryId == item.categoryId &&
            w.txType == item.txType,
      );
      if (idx >= 0) {
        final existing = _mlWeights[idx];
        _mlWeights[idx] = MlTokenWeight(
          token: existing.token,
          categoryId: existing.categoryId,
          txType: existing.txType,
          frequency: existing.frequency + 1,
        );
      } else {
        _mlWeights.add(item);
      }
    }
  }

  // ===== TRANSACTIONS CRUD =====

  Future<TransactionItem> addTransaction({
    required TransactionType type,
    required double amount,
    required int categoryId,
    required String note,
    required DateTime date,
    bool mlPredicted = false,
    int? recurringBillId,
  }) async {
    final nextId = _transactions.isEmpty
        ? 1
        : _transactions.map((t) => t.id).reduce((a, b) => a > b ? a : b) + 1;

    final tx = TransactionItem(
      id: nextId,
      type: type,
      amount: amount,
      categoryId: categoryId,
      recurringBillId: recurringBillId,
      note: note.trim(),
      mlPredicted: mlPredicted,
      transactionDate: date,
      createdAt: DateTime.now(),
    );

    _transactions.insert(0, tx);
    _transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));

    if (note.trim().isNotEmpty) {
      _recordMlLearning(
        note: note,
        categoryId: categoryId,
        txType: type,
        weightMultiplier: mlPredicted ? 1.5 : 3.0, // stronger boost on manual correction
      );
    }

    _syncStreakState();
    await _persist();
    notifyListeners();
    return tx;
  }

  Future<void> updateTransaction(TransactionItem updated) async {
    final idx = _transactions.indexWhere((t) => t.id == updated.id);
    if (idx < 0) return;

    _transactions[idx] = updated;
    _transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));

    if (updated.note.trim().isNotEmpty) {
      _recordMlLearning(
        note: updated.note,
        categoryId: updated.categoryId,
        txType: updated.type,
        weightMultiplier: 2.5,
      );
    }

    _syncStreakState();
    await _persist();
    notifyListeners();
  }

  Future<TransactionItem?> deleteTransaction(int id) async {
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx < 0) return null;
    final removed = _transactions.removeAt(idx);
    _syncStreakState();
    await _persist();
    notifyListeners();
    return removed;
  }

  Future<void> restoreTransaction(TransactionItem tx) async {
    _transactions.add(tx);
    _transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    _syncStreakState();
    await _persist();
    notifyListeners();
  }

  // ===== CATEGORIES CRUD =====

  Future<ExpenseCategory> createCategory({
    required String name,
    required TransactionType type,
    required String iconKey,
    required String colorHex,
    List<String> mlKeywords = const [],
    double? monthlyBudget,
  }) async {
    final nextId = _categories.isEmpty
        ? 1
        : _categories.map((c) => c.id).reduce((a, b) => a > b ? a : b) + 1;

    final category = ExpenseCategory(
      id: nextId,
      name: name.trim(),
      type: type,
      iconKey: iconKey,
      colorHex: colorHex,
      monthlyBudget: monthlyBudget,
      isDefault: false,
      mlKeywords: mlKeywords,
      createdAt: DateTime.now(),
    );

    _categories.add(category);
    _rebuildMlModel();
    await _persist();
    notifyListeners();
    return category;
  }

  Future<void> updateCategory(ExpenseCategory updated) async {
    final idx = _categories.indexWhere((c) => c.id == updated.id);
    if (idx < 0) return;
    _categories[idx] = updated;
    _rebuildMlModel();
    await _persist();
    notifyListeners();
  }

  bool canDeleteCategory(int categoryId) {
    final target = categoryById(categoryId);
    if (target == null) return false;
    return categoriesByType(target.type).length > 1;
  }

  int transactionCountForCategory(int categoryId) {
    return _transactions.where((t) => t.categoryId == categoryId).length;
  }

  Future<bool> deleteCategory(int categoryId) async {
    final target = categoryById(categoryId);
    if (target == null) return false;

    final sameTypeOthers =
        _categories.where((c) => c.type == target.type && c.id != categoryId).toList();
    // Always keep at least 1 category per transaction type
    if (sameTypeOthers.isEmpty) return false;

    // Prefer "Lainnya" / "Pemasukan Lain" as fallback, otherwise first remaining category
    final fallback = sameTypeOthers.firstWhere(
      (c) => c.name.toLowerCase().contains('lain'),
      orElse: () => sameTypeOthers.first,
    );

    _transactions = _transactions
        .map(
          (tx) => tx.categoryId == categoryId
              ? tx.copyWith(categoryId: fallback.id)
              : tx,
        )
        .toList();

    _bills = _bills
        .map(
          (b) => b.categoryId == categoryId
              ? b.copyWith(categoryId: fallback.id)
              : b,
        )
        .toList();

    _mlWeights.removeWhere((w) => w.categoryId == categoryId);
    _categories.removeWhere((c) => c.id == categoryId);

    _rebuildMlModel();
    await _persist();
    notifyListeners();
    return true;
  }

  // ===== RECURRING BILLS & STYLED NOTIFICATIONS =====

  Future<RecurringBill> addRecurringBill({
    required String title,
    required double amount,
    required int categoryId,
    required BillFrequency frequency,
    required DateTime nextDueDate,
    List<int> remindOffsets = const [3, 1, 0],
    String remindTime = '09:00',
    String note = '',
  }) async {
    final nextId = _bills.isEmpty
        ? 1
        : _bills.map((b) => b.id).reduce((a, b) => a > b ? a : b) + 1;

    final bill = RecurringBill(
      id: nextId,
      title: title.trim(),
      amount: amount,
      categoryId: categoryId,
      frequency: frequency,
      dueDay: nextDueDate.day,
      nextDueDate: nextDueDate,
      remindOffsets: remindOffsets,
      remindTime: remindTime,
      note: note.trim(),
      isActive: true,
    );

    _bills.add(bill);
    _bills.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    await _notificationService.scheduleBillReminders(bill);
    await _persist();
    notifyListeners();
    return bill;
  }

  Future<void> updateRecurringBill(RecurringBill updated) async {
    final idx = _bills.indexWhere((b) => b.id == updated.id);
    if (idx < 0) return;
    _bills[idx] = updated;
    _bills.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    await _notificationService.scheduleBillReminders(updated);
    await _persist();
    notifyListeners();
  }

  Future<void> deleteRecurringBill(int billId) async {
    _bills.removeWhere((b) => b.id == billId);
    await _notificationService.cancelBillReminders(billId);
    await _persist();
    notifyListeners();
  }

  /// 1-Tap Pay: logs the bill automatically as an expense transaction and advances next due date.
  Future<void> markBillAsPaid(int billId) async {
    final idx = _bills.indexWhere((b) => b.id == billId);
    if (idx < 0) return;
    final bill = _bills[idx];

    await addTransaction(
      type: TransactionType.expense,
      amount: bill.amount,
      categoryId: bill.categoryId,
      note: 'Tagihan Rutin: ${bill.title}',
      date: DateTime.now(),
      recurringBillId: bill.id,
    );

    final advanced = bill.copyWith(
      nextDueDate: bill.computeNextCycleDate(),
      lastPaidAt: DateTime.now(),
    );
    _bills[idx] = advanced;
    _bills.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    await _notificationService.scheduleBillReminders(advanced);
    await _persist();
    notifyListeners();
  }

  Future<void> previewBillNotification(RecurringBill bill) async {
    await _notificationService.triggerInstantStyledPreview(bill);
  }

  // ===== GAMIFICATION & SETTINGS =====

  Future<void> toggleZeroSpendToday() async {
    final todayKey = UserSettings.formatDateKey(DateTime.now());
    final dates = [..._settings.zeroSpendDates];
    if (dates.contains(todayKey)) {
      dates.remove(todayKey);
    } else {
      dates.add(todayKey);
    }
    _settings = _settings.copyWith(zeroSpendDates: dates);
    _syncStreakState();
    await _persist();
    notifyListeners();
  }

  Future<void> updateMonthlyBudgetLimit(double newLimit) async {
    if (newLimit <= 0) return;
    _settings = _settings.copyWith(monthlyBudgetLimit: newLimit);
    await _persist();
    notifyListeners();
  }

  // ===== EXCEL EXPORT =====

  Future<String> exportExcelReport({DateTime? month}) async {
    final targetTx = month == null ? _transactions : transactionsForMonth(month);
    final periodLabel =
        month == null ? 'Semua Periode' : NekoFormatters.monthYear(month);
    final rank = month == null ? currentRank : rankForMonth(month);

    return _excelExportService.exportAndShare(
      periodLabel: periodLabel,
      transactions: targetTx,
      categories: _categories,
      bills: _bills,
      rank: rank,
      monthlyBudgetLimit: _settings.monthlyBudgetLimit,
    );
  }
}
