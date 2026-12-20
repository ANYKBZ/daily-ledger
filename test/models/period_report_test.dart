import 'package:flutter_test/flutter_test.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:shou_zhi_ben/models/period_report.dart';

import '../support/in_memory_repository.dart';

void main() {
  late InMemoryLedgerRepository repository;

  setUp(() {
    repository = InMemoryLedgerRepository();
  });

  void record(
    DateTime date,
    int cents, [
    ExpenseCategory category = ExpenseCategory.food,
  ]) {
    repository.items.add(
      LedgerTransaction(
        date: date,
        type: category == ExpenseCategory.income
            ? TransactionType.income
            : TransactionType.expense,
        category: category,
        amountCents: cents,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
  }

  test('calendar navigation clamps short months and crosses years', () {
    expect(ReportPeriod.day.shift(DateTime(2025), -1), DateTime(2024, 12, 31));
    expect(
      ReportPeriod.month.shift(DateTime(2024, 1, 31), 1),
      DateTime(2024, 2, 29),
    );
    expect(
      ReportPeriod.month.shift(DateTime(2024, 12, 31), 1),
      DateTime(2025, 1, 31),
    );
    expect(
      ReportPeriod.year.shift(DateTime(2024, 2, 29), -1),
      DateTime(2023, 2, 28),
    );
  });

  test(
    'day uses transaction date including late entries, never creation time',
    () async {
      record(DateTime(2024, 2, 28), 10);
      record(DateTime(2024, 2, 29), 5, ExpenseCategory.income);
      record(DateTime(2024, 2, 29, 23, 59), 17);
      record(DateTime(2024, 3), 100);
      final report = await PeriodReport.load(
        repository,
        ReportPeriod.day,
        DateTime(2024, 2, 29, 12),
      );
      expect(report.start, DateTime(2024, 2, 29));
      expect(report.end, DateTime(2024, 3));
      expect(report.transactions, hasLength(2));
      expect(report.trend, isEmpty);
      expect(report.totals.balanceCents, -12);
    },
  );

  test(
    'leap month fills missing days and ranks only actual expenses',
    () async {
      record(DateTime(2024, 2), 19);
      record(DateTime(2024, 2, 29), 14, ExpenseCategory.transport);
      record(DateTime(2024, 2, 29), 8, ExpenseCategory.transport);
      record(DateTime(2024, 2, 29), 100, ExpenseCategory.income);
      final report = await PeriodReport.load(
        repository,
        ReportPeriod.month,
        DateTime(2024, 2, 29),
      );
      expect(report.trend, hasLength(29));
      expect(report.trend[1].totals.expenseCents, 0);
      expect(report.trend.last.totals.expenseCents, 22);
      expect(report.trend.last.totals.incomeCents, 100);
      expect(report.totals.expenseCents, 41);
      expect(report.categories.map((e) => e.key), [
        ExpenseCategory.transport,
        ExpenseCategory.food,
      ]);
    },
  );

  test(
    'year contains twelve months, excludes adjacent years and reflects edits',
    () async {
      record(DateTime(2023, 12, 31), 200);
      record(DateTime(2024), 90, ExpenseCategory.income);
      record(DateTime(2024, 12, 31), 50);
      record(DateTime(2025), 400);
      Future<PeriodReport> load() =>
          PeriodReport.load(repository, ReportPeriod.year, DateTime(2024, 6));

      final report = await load();
      expect(report.trend, hasLength(12));
      expect(report.trend.first.totals.incomeCents, 90);
      expect(report.trend.last.totals.expenseCents, 50);
      expect(report.end, DateTime(2025));
      expect(report.totals.balanceCents, 40);

      repository.items[2] = repository.items[2].copyWith(date: DateTime(2025));
      final updated = await load();
      expect(updated.categories, isEmpty);
      expect(updated.totals.balanceCents, 90);
    },
  );
}
