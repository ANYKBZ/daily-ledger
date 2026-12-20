import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shou_zhi_ben/l10n/generated/app_localizations.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:shou_zhi_ben/pages/report_page.dart';
import 'package:shou_zhi_ben/state/ledger_controller.dart';

import '../support/in_memory_repository.dart';

void main() {
  late LedgerController controller;
  late DateTime today;
  late (DateTime, DateTime, ExpenseCategory?) selection;

  setUp(() {
    controller = LedgerController(InMemoryLedgerRepository());
    final now = DateTime.now();
    today = DateTime(now.year, now.month, now.day);
  });

  tearDown(() => controller.dispose());

  Future<void> showReport(WidgetTester tester, {bool compact = false}) async {
    tester.view.physicalSize = compact
        ? const Size(320, 568)
        : const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(compact ? 'en' : 'zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: compact ? ThemeData.dark() : ThemeData.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(compact ? 2 : 1)),
              child: ReportPage(
                controller: controller,
                onSettings: () {},
                onDetails: (start, end, category) =>
                    selection = (start, end, category),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'year to month to day, then opens matching category and all details',
    (tester) async {
      await controller.add(
        type: TransactionType.expense,
        amountCents: 1234,
        category: ExpenseCategory.food,
        date: today,
      );
      await showReport(tester);
      expect(find.text(r'-$12.34'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.byType(PieChart), findsOneWidget);
      await tap(tester, find.text('年'));
      expect(find.text('每月支出'), findsOneWidget);
      await tap(tester, find.byKey(ValueKey('report-bar-${today.month - 1}')));
      expect(find.text('每日支出'), findsOneWidget);
      await tap(tester, find.byKey(ValueKey('report-bar-${today.day - 1}')));
      expect(find.text('当日结余'), findsOneWidget);
      expect(find.byType(BarChart), findsNothing);
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      await tap(tester, find.text('餐饮'));
      expect(selection, (today, tomorrow, ExpenseCategory.food));
      await tap(tester, find.textContaining('查看明细'));
      expect(selection, (today, tomorrow, null));
    },
  );

  testWidgets(
    'period selection is independent; controller changes update active report',
    (tester) async {
      await showReport(tester);
      expect(find.text('该期间暂无账目'), findsOneWidget);
      final selectedMonth = controller.selectedMonth;
      await tap(tester, find.byTooltip('上一期'));
      expect(controller.selectedMonth, selectedMonth);
      await tap(tester, find.text('返回当前'));

      await controller.add(
        type: TransactionType.income,
        amountCents: 999,
        category: ExpenseCategory.income,
        date: today,
      );
      await tester.pumpAndSettle();
      expect(find.text('该期间暂无支出'), findsOneWidget);
      expect(find.text('每日收入'), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);

      final saved = await controller.deleteTransaction(
        controller.transactions.single,
      );
      await tester.pumpAndSettle();
      expect(find.text('该期间暂无账目'), findsOneWidget);
      await controller.restoreTransaction(saved);
      await tester.pumpAndSettle();
      expect(find.text('每日收入'), findsOneWidget);
    },
  );

  testWidgets(
    'dark, English and large text with large amounts on narrow screens',
    (tester) async {
      await controller.add(
        type: TransactionType.expense,
        amountCents: 999999999,
        category: ExpenseCategory.transport,
        date: today,
      );
      await showReport(tester, compact: true);
      expect(tester.takeException(), isNull);
      expect(find.text(r'-$9,999,999.99'), findsOneWidget);
      await tap(tester, find.text('Transport'));
      expect(selection, (
        DateTime(today.year, today.month),
        DateTime(today.year, today.month + 1),
        ExpenseCategory.transport,
      ));
      expect(tester.takeException(), isNull);
    },
  );
}
