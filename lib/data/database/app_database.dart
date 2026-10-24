import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Opens the on-phone SQLite database and creates all tables.
/// Dates are stored as text (ISO format), money as numbers.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const _dbName = 'chickbook.db';

  /// Go up by one every time the table design changes.
  /// 1 = first version, 2 = added settings, 3 = added weigh-ins.
  static const _dbVersion = 3;

  /// The table design this version of the app understands.
  static int get schemaVersion => _dbVersion;

  Future<Database>? _opening;

  /// Use `await AppDatabase.instance.database` anywhere you need the database.
  Future<Database> get database => _opening ??= _open();

  /// Where the database file is stored on the phone.
  Future<String> get filePath async => join(await getDatabasesPath(), _dbName);

  /// Closes the database. Used just before a backup is restored.
  /// The next call to [database] opens it again.
  Future<void> close() async {
    final opening = _opening;
    if (opening == null) return;
    _opening = null;
    final db = await opening;
    await db.close();
  }

  Future<Database> _open() async {
    final path = await filePath;

    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        // Makes deleting a batch also delete its records
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Runs on a brand new phone install.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE batches (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        house TEXT,
        breed TEXT,
        supplier TEXT,
        start_date TEXT NOT NULL,
        end_date TEXT,
        initial_count INTEGER NOT NULL,
        cost_per_chick REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'active',
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE mortality_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        count INTEGER NOT NULL,
        kind TEXT NOT NULL DEFAULT 'death',
        cause TEXT,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE feed_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        feed_type TEXT NOT NULL,
        quantity_kg REAL NOT NULL,
        cost REAL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE vaccinations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        vaccine_name TEXT NOT NULL,
        scheduled_date TEXT NOT NULL,
        given_date TEXT,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        description TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        birds_sold INTEGER NOT NULL,
        total_amount REAL NOT NULL,
        buyer TEXT,
        notes TEXT
      )
    ''');

    // Indexes make "show me everything for this batch" fast
    for (final table in [
      'mortality_records',
      'feed_records',
      'vaccinations',
      'expenses',
      'sales',
    ]) {
      await db.execute('CREATE INDEX idx_${table}_batch ON $table(batch_id)');
    }

    await _createSettingsTable(db);
    await _createWeightTable(db);
  }

  /// Runs when an older database is opened by a newer version of the app.
  /// Your records are kept; we only add what is new.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createSettingsTable(db);
    }
    if (oldVersion < 3) {
      await _createWeightTable(db);
    }
  }

  Future<void> _createSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        name TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createWeightTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS weight_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        birds_weighed INTEGER NOT NULL,
        total_weight_kg REAL NOT NULL,
        notes TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_weight_records_batch '
      'ON weight_records(batch_id)',
    );
  }
}