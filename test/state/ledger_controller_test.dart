import 'package:flutter_test/flutter_test.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:shou_zhi_ben/state/ledger_controller.dart';

import '../support/in_memory_repository.dart';

class _FailingReads extends InMemoryLedgerRepository {
  bool unavailable = true;

  @override
  Future<List<LedgerTransaction>> transactionsForMonth(DateTime month) async {
    if (unavailable) throw Exception('Read unavailable');
    return super.transactionsForMonth(month);
  }
}

void main() {
  test(
    'failed refresh cannot turn a committed write into a failed save',
    () async {
      final repository = _FailingReads();
      final ledger = LedgerController(repository);
      addTearDown(ledger.dispose);
      await ledger.add(
        type: TransactionType.expense,
        amountCents: 999,
        category: ExpenseCategory.food,
        date: DateTime(2026, 10, 2),
      );
      expect(repository.items, hasLength(1));
      expect(ledger.loadFailed, isTrue);
      repository.unavailable = false;
      await ledger.load();
      expect(ledger.loadFailed, isFalse);
      expect(ledger.transactions.single.amountCents, 999);
      repository.unavailable = true;
      await ledger.nextMonth();
      expect(ledger.loadFailed, isTrue);
      expect(ledger.transactions, isEmpty);
      expect(ledger.selectedMonth.month, 11);
      await expectLater(ledger.load(propagateError: true), throwsException);
      await ledger.deleteTransaction(repository.items.single);
      expect(repository.items, isEmpty);
      expect(ledger.loadFailed, isTrue);
    },
  );
}
