import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shou_zhi_ben/l10n/generated/app_localizations.dart';
import 'package:shou_zhi_ben/models/exchange_rate_quote.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:shou_zhi_ben/pages/transactions_page.dart';
import 'package:shou_zhi_ben/services/exchange_rate_service.dart';
import 'package:shou_zhi_ben/state/ledger_controller.dart';
import 'package:shou_zhi_ben/widgets/month_switcher.dart';

import '../support/in_memory_repository.dart';

class _RateProvider implements ExchangeRateProvider {
  @override
  Future<ExchangeRateQuote> latest({
    required String baseCode,
    required String quoteCode,
    bool forceRefresh = false,
  }) async => ExchangeRateQuote(
    baseCode: baseCode,
    quoteCode: quoteCode,
    rate: 7,
    rateDate: DateTime(2025),
    fetchedAt: DateTime(2025),
  );
}

class _SlowDeleteRepository extends InMemoryLedgerRepository {
  final release = Completer<void>();

  @override
  Future<void> delete(int id) async {
    await release.future;
    await super.delete(id);
  }
}

LedgerTransaction _row(
  int id,
  DateTime date, [
  ExpenseCategory category = ExpenseCategory.food,
]) {
  return LedgerTransaction(
    id: id,
    type: TransactionType.expense,
    amountCents: 100 * id,
    category: category,
    date: date,
    note: 'row $id',
    createdAt: date,
    updatedAt: date,
  );
}

Future<void> _show(
  WidgetTester tester,
  LedgerController controller, {
  bool filtered = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: TransactionsPage(
        controller: controller,
        exchangeRateProvider: _RateProvider(),
        onRecordRequested: () {},
        start: filtered ? DateTime(2025, 1, 31) : null,
        end: filtered ? DateTime(2025, 2, 2) : null,
        category: filtered ? ExpenseCategory.food : null,
        preferCny: !filtered,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'drill-down filters cross-month dates and category, and refreshes after edit',
    (tester) async {
      final repository = InMemoryLedgerRepository()
        ..items.addAll([
          _row(1, DateTime(2025, 1, 30)),
          _row(2, DateTime(2025, 1, 31)),
          _row(3, DateTime(2025, 2, 1)),
          _row(4, DateTime(2025, 2, 1), ExpenseCategory.housing),
          _row(5, DateTime(2025, 2, 2)),
        ]);
      final controller = LedgerController(repository);
      addTearDown(controller.dispose);
      final original = controller.selectedMonth;
      await _show(tester, controller);
      expect(find.byType(MonthSwitcher), findsNothing);
      expect(find.textContaining('Food · '), findsOneWidget);
      expect(find.byType(Dismissible), findsNWidgets(2));
      expect(find.text('row 2'), findsOneWidget);
      expect(find.text('row 3'), findsOneWidget);
      await tester.tap(find.text('row 3'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '9.99');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text(r'-$9.99'), findsOneWidget);
      expect(controller.selectedMonth, original);
    },
  );

  testWidgets(
    'async delete hides the row immediately, then undo restores the filtered list',
    (tester) async {
      final repository = _SlowDeleteRepository()
        ..items.add(_row(3, DateTime(2025, 2, 1)));
      final controller = LedgerController(repository);
      addTearDown(controller.dispose);
      await _show(tester, controller);
      await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(repository.items, hasLength(1));
      expect(find.byType(Dismissible), findsNothing);
      expect(find.text('No transactions in this period'), findsOneWidget);
      repository.release.complete();
      await tester.pumpAndSettle();
      expect(repository.items, isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('row 3'), findsOneWidget);
      expect(repository.items, hasLength(1));
    },
  );

  testWidgets(
    'normal list keeps monthly navigation and honors CNY preference',
    (tester) async {
      final repository = InMemoryLedgerRepository()
        ..items.addAll([
          _row(1, DateTime(2025, 1, 31)),
          _row(2, DateTime(2025, 2, 1)),
        ]);
      final controller = LedgerController(repository);
      addTearDown(controller.dispose);
      await controller.selectMonth(DateTime(2025, 2));
      await _show(tester, controller, filtered: false);
      expect(find.text('-¥14.00'), findsOneWidget);
      await tester.tap(find.byKey(const Key('currency-converter-button')));
      await tester.pumpAndSettle();
      expect(find.text(r'-$2.00'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text(r'-$1.00'), findsOneWidget);
      expect(find.byKey(const Key('transaction-amount-1')), findsOneWidget);
    },
  );
}
