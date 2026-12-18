import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/models/category_model.dart';
import '../../domain/models/recurring_bill_model.dart';
import '../../domain/models/transaction_model.dart';
import '../../domain/models/user_settings_model.dart';
import '../../domain/services/ml_classifier_service.dart';
import '../seed/default_data.dart';
import 'sqlite_database_helper.dart';

class StorageSnapshot {
  const StorageSnapshot({
    required this.categories,
    required this.transactions,
    required this.bills,
    required this.mlWeights,
    required this.settings,
  });

  final List<ExpenseCategory> categories;
  final List<TransactionItem> transactions;
  final List<RecurringBill> bills;
  final List<MlTokenWeight> mlWeights;
  final UserSettings settings;
}

/// Cross-platform offline-first local storage:
/// - Uses SQLite (`sqflite`) on Android/iOS for full relational persistence.
/// - Automatically uses SharedPreferences JSON storage on Web / unit-test environments.
class LocalStorageService {
  LocalStorageService({this.forceMemoryOrPrefs = false});

  final bool forceMemoryOrPrefs;

  static const _prefsKey = 'nekozeni_storage_v1';

  bool get _useSqlite =>
      !kIsWeb &&
      !forceMemoryOrPrefs &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<StorageSnapshot> loadAll() async {
    if (_useSqlite) {
      return _loadFromSqlite();
    }
    return _loadFromPrefs();
  }

  Future<void> saveAll(StorageSnapshot snapshot) async {
    if (_useSqlite) {
      await _syncToSqlite(snapshot);
    } else {
      await _saveToPrefs(snapshot);
    }
  }

  Future<StorageSnapshot> _loadFromSqlite() async {
    final db = await SqliteDatabaseHelper.instance.database;
    final catRows = await db.query('categories', orderBy: 'id ASC');
    if (catRows.isEmpty) {
      final seeded = _buildSeedSnapshot();
      await _syncToSqlite(seeded);
      return seeded;
    }

    final txRows =
        await db.query('transactions', orderBy: 'transaction_date DESC, id DESC');
    final billRows = await db.query('recurring_bills', orderBy: 'next_due_date ASC');
    final mlRows = await db.query('ml_token_weights');
    final settingRows = await db.query('user_settings', where: 'id = 1');

    return StorageSnapshot(
      categories: catRows.map(ExpenseCategory.fromMap).toList(),
      transactions: txRows.map(TransactionItem.fromMap).toList(),
      bills: billRows.map(RecurringBill.fromMap).toList(),
      mlWeights: mlRows.map(MlTokenWeight.fromMap).toList(),
      settings: settingRows.isEmpty
          ? const UserSettings()
          : UserSettings.fromMap(settingRows.first),
    );
  }

  Future<void> _syncToSqlite(StorageSnapshot snapshot) async {
    final db = await SqliteDatabaseHelper.instance.database;
    await db.transaction((txn) async {
      await txn.delete('categories');
      for (final c in snapshot.categories) {
        await txn.insert(
          'categories',
          c.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.delete('transactions');
      for (final t in snapshot.transactions) {
        await txn.insert(
          'transactions',
          t.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.delete('recurring_bills');
      for (final b in snapshot.bills) {
        await txn.insert(
          'recurring_bills',
          b.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.delete('ml_token_weights');
      for (final w in snapshot.mlWeights) {
        final map = w.toMap()..['updated_at'] = DateTime.now().toIso8601String();
        await txn.insert(
          'ml_token_weights',
          map,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.insert(
        'user_settings',
        snapshot.settings.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<StorageSnapshot> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) {
      final seeded = _buildSeedSnapshot();
      await _saveToPrefs(seeded);
      return seeded;
    }

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final categories = ((decoded['categories'] as List?) ?? [])
        .map((e) => ExpenseCategory.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final transactions = ((decoded['transactions'] as List?) ?? [])
        .map((e) => TransactionItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final bills = ((decoded['bills'] as List?) ?? [])
        .map((e) => RecurringBill.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final mlWeights = ((decoded['mlWeights'] as List?) ?? [])
        .map((e) => MlTokenWeight.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final settingsMap = decoded['settings'] as Map?;

    return StorageSnapshot(
      categories:
          categories.isEmpty ? NekoDefaultData.defaultCategories() : categories,
      transactions: transactions,
      bills: bills,
      mlWeights: mlWeights,
      settings: settingsMap == null
          ? const UserSettings()
          : UserSettings.fromMap(Map<String, dynamic>.from(settingsMap)),
    );
  }

  Future<void> _saveToPrefs(StorageSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode({
      'categories': snapshot.categories.map((e) => e.toMap()).toList(),
      'transactions': snapshot.transactions.map((e) => e.toMap()).toList(),
      'bills': snapshot.bills.map((e) => e.toMap()).toList(),
      'mlWeights': snapshot.mlWeights.map((e) => e.toMap()).toList(),
      'settings': snapshot.settings.toMap(),
    });
    await prefs.setString(_prefsKey, payload);
  }

  StorageSnapshot _buildSeedSnapshot() {
    return StorageSnapshot(
      categories: NekoDefaultData.defaultCategories(),
      transactions: NekoDefaultData.starterTransactions(),
      bills: NekoDefaultData.starterBills(),
      mlWeights: const [],
      settings: const UserSettings(monthlyBudgetLimit: 3000000),
    );
  }
}
