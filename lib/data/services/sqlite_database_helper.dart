import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class SqliteDatabaseHelper {
  SqliteDatabaseHelper._();
  static final SqliteDatabaseHelper instance = SqliteDatabaseHelper._();

  static const _dbName = 'nekozeni_v1.db';
  static const _dbVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbDir = await getDatabasesPath();
    final fullPath = p.join(dbDir, _dbName);
    _database = await openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: _onCreate,
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        monthly_budget REAL,
        is_default INTEGER NOT NULL DEFAULT 0,
        ml_keywords TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        category_id INTEGER NOT NULL,
        recurring_bill_id INTEGER,
        note TEXT NOT NULL DEFAULT '',
        ml_predicted INTEGER NOT NULL DEFAULT 0,
        transaction_date TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ml_token_weights (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        token TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        tx_type TEXT NOT NULL,
        frequency INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL,
        UNIQUE(token, category_id, tx_type)
      )
    ''');

    await db.execute('''
      CREATE TABLE recurring_bills (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category_id INTEGER NOT NULL,
        frequency TEXT NOT NULL,
        due_day INTEGER NOT NULL,
        next_due_date TEXT NOT NULL,
        remind_offsets TEXT NOT NULL DEFAULT '3,1,0',
        remind_time TEXT NOT NULL DEFAULT '09:00',
        note TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 1,
        last_paid_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE user_settings (
        id INTEGER PRIMARY KEY,
        monthly_budget_limit REAL NOT NULL DEFAULT 3000000,
        current_streak INTEGER NOT NULL DEFAULT 0,
        best_streak INTEGER NOT NULL DEFAULT 0,
        last_logged_date TEXT,
        zero_spend_dates TEXT NOT NULL DEFAULT ''
      )
    ''');
  }
}
