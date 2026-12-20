import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:shou_zhi_ben/services/ledger_archive.dart';

void main() {
  final expense = LedgerTransaction(
    id: 4294967297,
    type: TransactionType.expense,
    amountCents: 9007199254740993,
    category: ExpenseCategory.food,
    date: DateTime(2024, 2, 29),
    note: '午饭,"套餐"\r\n第二行',
    source: TransactionSource.receipt,
    createdAt: DateTime.fromMillisecondsSinceEpoch(1709200000123),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(1709200000456),
  );
  final income = LedgerTransaction(
    id: 2,
    type: TransactionType.income,
    amountCents: 1,
    category: ExpenseCategory.income,
    date: DateTime(2025),
    createdAt: DateTime(2025),
    updatedAt: DateTime(2025),
  );

  String withRows(List<Object?> rows) {
    final data = jsonDecode(LedgerArchive.toJson([])) as Map<String, dynamic>;
    data['transactions'] = rows;
    return jsonEncode(data);
  }

  void reject(String text) {
    expect(() => LedgerArchive.parse(text), throwsFormatException);
  }

  test(
    'round-trips every SQLite field including nulls and native 64-bit integers',
    () {
      final original = [expense, income];
      final restored = LedgerArchive.parse(LedgerArchive.toJson(original));
      expect(restored.map((e) => e.toMap()), original.map((e) => e.toMap()));
      expect(restored.first.date.isUtc, isFalse);
      expect(restored.first.amountCents, 9007199254740993);
      expect(LedgerArchive.parse(LedgerArchive.toJson([])), isEmpty);
    },
  );

  test(
    'CSV keeps cents intact, quotes multiline text, and doubles embedded quotes',
    () {
      final csv = LedgerArchive.toCsv([expense, income]);
      expect(
        csv,
        startsWith('\uFEFFid,transaction_date,type,category,amount_cents,'),
      );
      expect(
        csv,
        contains(
          '4294967297,2024-02-29,expense,food,9007199254740993,'
          '"午饭,""套餐""\r\n第二行",receipt,1709200000123,1709200000456\r\n',
        ),
      );
      expect(csv, contains('2,2025-01-01,income,income,1,"",manual,'));
      reject(csv);
    },
  );

  test('spreadsheet formula guards never change raw backup notes', () {
    for (final note in [
      '=1+2',
      '+1',
      '-2',
      '@SUM(A1)',
      '  =3',
      '\ttext',
      '\rtext',
      '\ntext',
      '＝1',
    ]) {
      final rows = [expense.copyWith(note: note)];
      expect(LedgerArchive.toCsv(rows), contains(',"\'$note",'));
      expect(LedgerArchive.parse(LedgerArchive.toJson(rows)).single.note, note);
    }
  });

  test(
    'rejects unrelated JSON, wrong format, version, currency, or missing fields',
    () {
      for (final text in [
        '{',
        '[]',
        '{}',
        'null',
        '1',
        withRows([null]),
      ]) {
        reject(text);
      }
      final data = jsonDecode(LedgerArchive.toJson([])) as Map<String, dynamic>;
      for (final patch in [
        {'version': 2},
        {'version': 1.0},
        {'format': 'other'},
        {'currency': 'CNY'},
        {'transactions': {}},
      ]) {
        reject(jsonEncode({...data, ...patch}));
      }
      reject(withRows([expense.toMap()..remove('note')]));
      reject(withRows([expense.toMap()..remove('id')]));
    },
  );

  test('rejects duplicate or exhausted ids and overflow without wrapping', () {
    final row = expense.toMap();
    reject(withRows([row, row]));
    for (final value in [0, -1, 1.5, null, '3', 0x7fffffffffffffff]) {
      reject(
        withRows([
          {...row, 'id': value},
        ]),
      );
    }
    for (final value in [0, -1, 1.5, null, '3']) {
      reject(
        withRows([
          {...row, 'amount_cents': value},
        ]),
      );
    }
    reject(
      withRows([row]).replaceFirst('9007199254740993', '9223372036854775808'),
    );
    reject(
      withRows([
        {...row, 'amount_cents': 0x7fffffffffffffff},
        income.toMap(),
      ]),
    );
  });

  test(
    'rejects normalized dates, invalid timestamps, categories and field types',
    () {
      final row = expense.toMap();
      for (final date in [
        '2025-02-29',
        '2024-02-30',
        '2024-13-01',
        '2024-2-01',
        '0000-01-01',
        '2024-12-31T23:00:00Z',
        '2024-01-01+01:00',
      ]) {
        reject(
          withRows([
            {...row, 'transaction_date': date},
          ]),
        );
      }
      for (final patch in [
        {'type': 'income'},
        {'type': 'unknown'},
        {'category': 'income'},
        {'category': 'unknown'},
        {'source': 'cloud'},
        {'note': 123},
        {'created_at': 'yesterday'},
        {'updated_at': 8640000000000001},
        {'created_at': -8640000000000001},
        {'unrecognized': true},
      ]) {
        reject(
          withRows([
            {...row, ...patch},
          ]),
        );
      }
    },
  );
}
