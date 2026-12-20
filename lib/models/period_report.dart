import '../core/formatters.dart';
import '../data/ledger_repository.dart';
import 'ledger_transaction.dart';
import 'monthly_summary.dart';

enum ReportPeriod {
  day,
  month,
  year;

  DateTime start(DateTime date) => switch (this) {
    ReportPeriod.day => DateTools.dateOnly(date),
    ReportPeriod.month => DateTools.monthOnly(date),
    ReportPeriod.year => DateTime(date.year),
  };

  // Use calendar arithmetic, not a 24-hour duration across a DST boundary.
  DateTime shift(DateTime date, int offset) {
    if (this == day) {
      return DateTime(date.year, date.month, date.day + offset);
    }
    final target = DateTime(
      date.year,
      date.month + (this == year ? offset * 12 : offset),
    );
    final last = DateTime(target.year, target.month + 1, 0).day;
    return DateTime(
      target.year,
      target.month,
      date.day > last ? last : date.day,
    );
  }
}

typedef ReportBucket = ({DateTime start, MonthlySummary totals});

class PeriodReport {
  const PeriodReport._({
    required this.period,
    required this.start,
    required this.end,
    required this.transactions,
    required this.totals,
    required this.trend,
  });

  final ReportPeriod period;
  final DateTime start;

  /// Exclusive local calendar boundary, also used by the detail filter.
  final DateTime end;
  final List<LedgerTransaction> transactions;
  final MonthlySummary totals;
  final List<ReportBucket> trend;

  List<MapEntry<ExpenseCategory, int>> get categories =>
      totals.expensesByCategory.entries
          .where((entry) => entry.value > 0)
          .toList()
        ..sort((a, b) {
          final amount = b.value.compareTo(a.value);
          return amount != 0 ? amount : a.key.index.compareTo(b.key.index);
        });

  static Future<PeriodReport> load(
    LedgerRepository repository,
    ReportPeriod period,
    DateTime date,
  ) async {
    final start = period.start(date);
    final end = period.shift(start, 1);
    final transactions = <LedgerTransaction>[];
    for (
      var month = DateTools.monthOnly(start);
      month.isBefore(end);
      month = DateTime(month.year, month.month + 1)
    ) {
      final rows = await repository.transactionsForMonth(month);
      transactions.addAll(
        rows.where((row) {
          final date = DateTools.dateOnly(row.date);
          return !date.isBefore(start) && date.isBefore(end);
        }),
      );
    }

    // No hourly trend: the ledger only records a date, not a purchase time.
    final trend = <ReportBucket>[];
    if (period != ReportPeriod.day) {
      final unit = period == ReportPeriod.year
          ? ReportPeriod.month
          : ReportPeriod.day;
      final grouped = <DateTime, List<LedgerTransaction>>{};
      for (final row in transactions) {
        (grouped[unit.start(row.date)] ??= []).add(row);
      }
      for (
        var cursor = start;
        cursor.isBefore(end);
        cursor = unit.shift(cursor, 1)
      ) {
        trend.add((
          start: cursor,
          totals: MonthlySummary.fromTransactions(grouped[cursor] ?? const []),
        ));
      }
    }

    return PeriodReport._(
      period: period,
      start: start,
      end: end,
      transactions: List.unmodifiable(transactions),
      totals: MonthlySummary.fromTransactions(transactions),
      trend: List.unmodifiable(trend),
    );
  }
}
