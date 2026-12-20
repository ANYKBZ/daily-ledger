import 'dart:convert';

import '../models/ledger_transaction.dart';

/// Portable backups of persisted transactions. Dates are local calendar days;
/// timestamps and amounts retain the SQLite units (epoch milliseconds, cents).
abstract final class LedgerArchive {
  static const _format = 'shou_zhi_ben';
  static const _version = 1;
  static const _maxInt = 0x7fffffffffffffff;
  static const _maxMillis = 8640000000000000;
  static final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final _formula = RegExp(
    r'^[\s\x00-\x20\u200B-\u200F\uFEFF]*[=+\-@＝＋－＠\t\r\n]',
  );

  static String toJson(List<LedgerTransaction> transactions) {
    _validate(transactions);
    return jsonEncode({
      'format': _format,
      'version': _version,
      'currency': 'USD',
      'transactions': [for (final row in transactions) row.toMap()],
    });
  }

  static List<LedgerTransaction> parse(String text) {
    final data = jsonDecode(text);
    if (data is! Map<String, Object?> ||
        data.length != 4 ||
        data['format'] != _format ||
        data['version'] is! int ||
        data['version'] != _version ||
        data['currency'] != 'USD') {
      throw const FormatException('Unsupported ledger backup');
    }
    final rows = data['transactions'];
    if (rows is! List<Object?>) {
      throw const FormatException('Missing transaction list');
    }
    final transactions = rows.map(_parseRow).toList(growable: false);
    _validate(transactions);
    return transactions;
  }

  static LedgerTransaction _parseRow(Object? row) {
    if (row is! Map<String, Object?> ||
        row.length != 9 ||
        row['id'] is! int ||
        row['amount_cents'] is! int ||
        row['type'] is! String ||
        row['category'] is! String ||
        row['source'] is! String ||
        !row.containsKey('note') ||
        (row['note'] != null && row['note'] is! String) ||
        !_timestamp(row['created_at']) ||
        !_timestamp(row['updated_at'])) {
      throw const FormatException('Invalid transaction fields');
    }
    final date = row['transaction_date'];
    if (date is! String || !_datePattern.hasMatch(date)) {
      throw const FormatException('Expected a local calendar date');
    }
    try {
      final result = LedgerTransaction.fromMap(row);
      // DateTime.parse normalizes impossible dates, e.g. Feb 30 into March.
      if (result.date.month != int.parse(date.substring(5, 7)) ||
          result.date.day != int.parse(date.substring(8))) {
        throw const FormatException('Invalid calendar date');
      }
      return result;
    } on ArgumentError {
      throw const FormatException('Invalid transaction value');
    }
  }

  static bool _timestamp(Object? value) =>
      value is int && value >= -_maxMillis && value <= _maxMillis;

  static void _validate(List<LedgerTransaction> transactions) {
    final ids = <int>{};
    var remaining = _maxInt;
    for (final transaction in transactions) {
      final id = transaction.id;
      // The top SQLite rowid would prevent the next AUTOINCREMENT insert.
      if (id == null || id <= 0 || id == _maxInt || !ids.add(id)) {
        throw const FormatException('Invalid or duplicate transaction id');
      }
      if (transaction.amountCents <= 0 || transaction.amountCents > remaining) {
        throw const FormatException('Invalid amount or ledger overflow');
      }
      remaining -= transaction.amountCents;
      if (transaction.date.year < 1 ||
          transaction.date.year > 9999 ||
          (transaction.type == TransactionType.income) !=
              (transaction.category == ExpenseCategory.income)) {
        throw const FormatException('Invalid date or category');
      }
    }
  }

  static String toCsv(List<LedgerTransaction> transactions) {
    final csv = StringBuffer(
      '\uFEFFid,transaction_date,type,category,amount_cents,note,source,created_at,updated_at\r\n',
    );
    for (final transaction in transactions) {
      final row = transaction.toMap();
      // Quoting delimits fields; a leading apostrophe also prevents evaluation
      // of user-entered formulas. Never apply this change to the JSON backup.
      var note = transaction.note ?? '';
      if (_formula.hasMatch(note)) note = "'$note";
      csv.write(
        [
          row['id'],
          row['transaction_date'],
          row['type'],
          row['category'],
          row['amount_cents'],
          '"${note.replaceAll('"', '""')}"',
          row['source'],
          row['created_at'],
          row['updated_at'],
        ].join(','),
      );
      csv.write('\r\n');
    }
    return csv.toString();
  }
}
