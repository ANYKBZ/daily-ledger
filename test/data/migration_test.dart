import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shou_zhi_ben/data/ledger_repository.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Keep the original on-disk schema and rows independent of the v2 writer.
const _december = <String, Object?>{
  'id': 7,
  'type': 'expense',
  'amount_cents': 1299,
  'category': 'food',
  'transaction_date': '2025-12-31',
  'note': '晚餐，含"饮料"\n两人',
  'source': 'receipt',
  'created_at': 1767200000123,
  'updated_at': 1767200000456,
};

const _january = <String, Object?>{
  'id': 41,
  'type': 'income',
  'amount_cents': 500000,
  'category': 'income',
  'transaction_date': '2026-01-01',
  'note': null,
  'source': 'manual',
  'created_at': 1767300000123,
  'updated_at': 1767300000123,
};

Future<void> _seedVersionOne(String path) async {
  final db = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, version) async {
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
        await db.insert('ledger_transactions', _december);
        await db.insert('ledger_transactions', _january);
      },
    ),
  );
  try {
    expect(await db.getVersion(), 1);
  } finally {
    await db.close();
  }
}

void main() {
  late Directory directory;
  late String path;
  late SqfliteLedgerRepository repository;
  final december = LedgerTransaction.fromMap(_december);
  final january = LedgerTransaction.fromMap(_january);

  SqfliteLedgerRepository openRepository() => SqfliteLedgerRepository(
    databaseFactoryOverride: databaseFactoryFfi,
    databasePath: path,
  );

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('ledger_upgrade_');
    path = p.join(directory.path, 'test.db');
    repository = openRepository();
  });

  tearDown(() async {
    try {
      await repository.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('v1 upgrades once; concurrent startup reads preserve all fields and month boundaries', () async {
    await _seedVersionOne(path);

    for (var launch = 0; launch < 2; launch++) {
      final (preferences, rows, previous, current) = await (
        repository.readPreferences(),
        repository.allTransactions(),
        repository.transactionsForMonth(DateTime(2025, 12, 10)),
        repository.transactionsForMonth(DateTime(2026, 1, 28)),
      ).wait;
      expect(preferences, launch == 0 ? null : '{"theme":"dark"}');
      expect(rows.map((e) => e.toMap()), [_january, _december]);
      expect(previous.single.toMap(), _december);
      expect(current.single.toMap(), _january);
      expect(await repository.transactionsForMonth(DateTime(2026, 2)), isEmpty);

      if (launch == 0) {
        await repository.writePreferences('{"theme":"light"}');
        await repository.writePreferences('{"theme":"dark"}');
      }
      await repository.close();
      repository = openRepository();
    }

    final db = await databaseFactoryFfi.openDatabase(path);
    try {
      expect(await db.getVersion(), 2);
      expect(await db.query('preferences'), [
        {'id': 1, 'value': '{"theme":"dark"}'},
      ]);
    } finally {
      await db.close();
    }
  });

  test('empty ledger imports once; reopening preserves ids, preferences and sequence', () async {
    await repository.writePreferences('{"locale":"zh"}');
    expect(await repository.importIntoEmptyLedger([december, january]), isTrue);
    await repository.close();

    final other = december.copyWith(id: 50, amountCents: 999);
    expect(await repository.importIntoEmptyLedger([other]), isFalse);
    expect(await repository.readPreferences(), '{"locale":"zh"}');
    final rows = await repository.allTransactions();
    expect(rows.map((e) => e.toMap()), [_january, _december]);
    final inserted = await repository.insert(other);
    expect(inserted.id, 42);
  });

  test(
    'a stale undo cannot overwrite an imported row with the same ID',
    () async {
      final old = await repository.insert(december);
      await repository.delete(old.id!);
      final replacement = january.copyWith(id: old.id);
      expect(await repository.importIntoEmptyLedger([replacement]), isTrue);
      await expectLater(
        repository.restore(old),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        (await repository.allTransactions()).single.toMap(),
        replacement.toMap(),
      );
    },
  );

  test(
    'a failed second insert rolls back the batch and permits retry',
    () async {
      await repository.writePreferences('{"locale":"en"}');
      final conflict = january.copyWith(id: december.id);
      await expectLater(
        repository.importIntoEmptyLedger([december, conflict]),
        throwsA(isA<DatabaseException>()),
      );
      await repository.close();
      expect(await repository.allTransactions(), isEmpty);
      expect(await repository.readPreferences(), '{"locale":"en"}');
      expect(await repository.importIntoEmptyLedger([january]), isTrue);
      expect((await repository.allTransactions()).single.toMap(), _january);
    },
  );
}
