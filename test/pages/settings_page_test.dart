import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shou_zhi_ben/app.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:shou_zhi_ben/pages/settings_page.dart';
import 'package:shou_zhi_ben/services/ledger_archive.dart';

import '../support/in_memory_repository.dart';

const _channel = MethodChannel('daily_ledger/device_features');

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openSettings(
  WidgetTester tester,
  InMemoryLedgerRepository repository,
) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    DailyLedgerApp(repository: repository, locale: const Locale('en')),
  );
  await tester.pumpAndSettle();
  await _tap(tester, find.byKey(const Key('open-settings')).hitTestable());
}

LedgerTransaction _transaction(int id) {
  final now = DateTime.now();
  return LedgerTransaction(
    id: id,
    type: TransactionType.expense,
    amountCents: 2480,
    category: ExpenseCategory.food,
    date: DateTime(now.year, now.month, now.day),
    note: 'Lunch',
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets('dark mode and language survive reopening the ledger', (
    tester,
  ) async {
    final repository = InMemoryLedgerRepository();
    await _openSettings(tester, repository);
    await _tap(tester, find.byKey(const Key('pref-mode')));
    await _tap(tester, find.text('Dark'));
    expect(
      Theme.of(tester.element(find.byType(SettingsPage))).brightness,
      Brightness.dark,
    );
    await _tap(tester, find.byKey(const Key('pref-language')));
    await _tap(tester, find.byKey(const Key('pref-language-zh')));
    expect(find.text('设置'), findsOneWidget);
    expect(find.text('深色'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      DailyLedgerApp(repository: repository, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.text('记一笔'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('记一笔'))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('lock changes and resume require successful authentication', (
    tester,
  ) async {
    final results = [false, true, false, true, false, true];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      expect(call.method, 'authenticate');
      return results.removeAt(0);
    });
    await _openSettings(tester, InMemoryLedgerRepository());
    final lock = find.byKey(const Key('pref-lock'));
    bool enabled() => tester
        .widget<CupertinoSwitch>(
          find.descendant(of: lock, matching: find.byType(CupertinoSwitch)),
        )
        .value;

    await _tap(tester, lock);
    expect(enabled(), isFalse);
    await _tap(tester, lock);
    expect(enabled(), isTrue);

    final unlock = find.text('Unlock Daily Ledger');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(lock, findsNothing);
    expect(unlock, findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(lock, findsNothing);
    await _tap(tester, unlock);
    expect(unlock, findsOneWidget);
    expect(lock, findsNothing);
    await _tap(tester, unlock);
    expect(unlock, findsNothing);
    expect(enabled(), isTrue);

    await _tap(tester, lock);
    expect(enabled(), isTrue);
    await _tap(tester, lock);
    expect(enabled(), isFalse);
    expect(results, isEmpty);
  }, variant: ios);

  testWidgets('restore requires confirmation and refreshes the current month', (
    tester,
  ) async {
    final repository = InMemoryLedgerRepository();
    final source = _transaction(11);
    final backup = LedgerArchive.toJson([source]);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      expect(call.method, 'pickBackup');
      return backup;
    });
    await _openSettings(tester, repository);
    final restore = find.byKey(const Key('pref-restore'));
    await _tap(tester, restore);
    expect(find.text('Transactions to restore: 1. Continue?'), findsOneWidget);
    expect(repository.items, isEmpty);
    await _tap(tester, find.text('Cancel'));
    expect(repository.items, isEmpty);

    await _tap(tester, restore);
    await _tap(tester, find.byKey(const Key('pref-confirm-restore')));
    expect(repository.items.single.toMap(), source.toMap());
    final settings = tester.widget<SettingsPage>(find.byType(SettingsPage));
    expect(settings.controller.transactions.single.toMap(), source.toMap());
    expect(find.text('Transactions restored.'), findsOneWidget);
  }, variant: ios);

  testWidgets(
    'restore refuses an existing ledger even after the picker opens',
    (tester) async {
      final repository = InMemoryLedgerRepository();
      var picks = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
        call,
      ) async {
        expect(call.method, 'pickBackup');
        picks++;
        return LedgerArchive.toJson([_transaction(11)]);
      });
      await _openSettings(tester, repository);
      final restore = find.byKey(const Key('pref-restore'));
      await _tap(tester, restore);
      final existing = _transaction(12);
      repository.items.add(existing);
      await _tap(tester, find.byKey(const Key('pref-confirm-restore')));
      final refusal = find.text(
        'Restore requires an empty ledger. No entries were changed.',
      );
      expect(refusal, findsOneWidget);
      expect(repository.items, [existing]);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await _tap(tester, restore);
      expect(picks, 1);
      expect(refusal, findsOneWidget);
      expect(repository.items, [existing]);
    },
    variant: ios,
  );

  testWidgets('invalid backups never reach the restore confirmation', (
    tester,
  ) async {
    final repository = InMemoryLedgerRepository();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      expect(call.method, 'pickBackup');
      return '{"transactions": []}';
    });
    await _openSettings(tester, repository);
    await _tap(tester, find.byKey(const Key('pref-restore')));
    expect(find.byKey(const Key('pref-confirm-restore')), findsNothing);
    expect(find.textContaining('Invalid backup.'), findsOneWidget);
    expect(repository.items, isEmpty);
  }, variant: ios);
}
