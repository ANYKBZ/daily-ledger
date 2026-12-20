import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/formatters.dart';
import '../models/ledger_transaction.dart';

abstract interface class LedgerRepository {
  Future<List<LedgerTransaction>> allTransactions();
  Future<bool> importIntoEmptyLedger(List<LedgerTransaction> rows);
  Future<String?> readPreferences();
  Future<void> writePreferences(String value);

  Future<List<LedgerTransaction>> transactionsForMonth(DateTime month);

  Future<LedgerTransaction> insert(LedgerTransaction transaction);

  Future<void> update(LedgerTransaction transaction);

  Future<void> delete(int id);

  Future<void> restore(LedgerTransaction transaction);

  Future<void> close();
}

class SqfliteLedgerRepository implements LedgerRepository {
  SqfliteLedgerRepository({
    DatabaseFactory? databaseFactoryOverride,
    this.databasePath,
  }) : _databaseFactory = databaseFactoryOverride ?? databaseFactory;

  final DatabaseFactory _databaseFactory;
  final String? databasePath;
  Future<Database>? _database;

  Future<Database> get _db =>
      _database ??= _open().catchError((Object error, StackTrace trace) {
        // A transient open error must not poison the next user-initiated retry.
        _database = null;
        Error.throwWithStackTrace(error, trace);
      });

  Future<Database> _open() async {
    final path =
        databasePath ??
        p.join(await _databaseFactory.getDatabasesPath(), 'daily_ledger.db');
    final database = await _databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) await _createPreferences(db);
        },
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await _createPreferences(db);
          await db.execute('''
            CREATE TABLE ledger_transactions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
              amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
              category TEXT NOT NULL,
              transaction_date TEXT NOT NULL,
              note TEXT,
              source TEXT NOT NULL CHECK (source IN ('manual', 'receipt')),
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE INDEX ledger_transactions_date_idx
            ON ledger_transactions(transaction_date DESC)
          ''');
        },
      ),
    );
    return database;
  }

  static Future<void> _createPreferences(Database db) => db.execute(
    'CREATE TABLE preferences (id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
  );

  @override
  Future<String?> readPreferences() async {
    final rows = await (await _db).query('preferences', where: 'id = 1');
    return rows.firstOrNull?['value'] as String?;
  }

  @override
  Future<void> writePreferences(String value) async {
    await (await _db).insert('preferences', {
      'id': 1,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<LedgerTransaction>> allTransactions() async {
    final rows = await (await _db).query(
      'ledger_transactions',
      orderBy: 'transaction_date DESC, created_at DESC',
    );
    return rows.map(LedgerTransaction.fromMap).toList(growable: false);
  }

  @override
  Future<bool> importIntoEmptyLedger(List<LedgerTransaction> rows) async {
    return (await _db).transaction((txn) async {
      if ((await txn.query(
        'ledger_transactions',
        columns: ['id'],
        limit: 1,
      )).isNotEmpty) {
        return false;
      }
      final batch = txn.batch();
      for (final row in rows) {
        batch.insert('ledger_transactions', row.toMap());
      }
      await batch.commit(noResult: true);
      return true;
    });
  }

  @override
  Future<List<LedgerTransaction>> transactionsForMonth(DateTime month) async {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final rows = await (await _db).query(
      'ledger_transactions',
      where: 'transaction_date >= ? AND transaction_date < ?',
      whereArgs: [DateTools.databaseDate(start), DateTools.databaseDate(end)],
      orderBy: 'transaction_date DESC, created_at DESC',
    );
    return rows.map(LedgerTransaction.fromMap).toList(growable: false);
  }

  @override
  Future<LedgerTransaction> insert(LedgerTransaction transaction) async {
    final id = await (await _db).insert(
      'ledger_transactions',
      transaction.toMap(includeId: false),
    );
    return transaction.copyWith(id: id);
  }

  @override
  Future<void> update(LedgerTransaction transaction) async {
    final id = transaction.id;
    if (id == null) {
      throw ArgumentError('Cannot update a transaction without id');
    }
    await (await _db).update(
      'ledger_transactions',
      transaction.toMap(includeId: false),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> delete(int id) async {
    await (await _db).delete(
      'ledger_transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> restore(LedgerTransaction transaction) async {
    await (await _db).insert(
      'ledger_transactions',
      transaction.toMap(),
      // A late undo must never overwrite a row imported from a backup.
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  @override
  Future<void> close() async {
    await (await _database)?.close();
    _database = null;
  }
}
