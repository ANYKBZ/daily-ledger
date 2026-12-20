import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shou_zhi_ben/app.dart';
import 'package:shou_zhi_ben/l10n/generated/app_localizations.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:shou_zhi_ben/pages/entry_page.dart';
import 'package:shou_zhi_ben/state/ledger_controller.dart';

import '../support/in_memory_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets('receipt cancellation is silent and denied access is explained', (
    tester,
  ) async {
    await _pumpPicker(tester, (source) async {
      if (source == ImageSource.camera) {
        throw PlatformException(code: 'camera_access_denied');
      }
      return null;
    });
    await _pick(tester, 'Choose from library');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    await _pick(tester, 'Take photo');
    expect(
      find.text('Camera or photo library is unavailable.'),
      findsOneWidget,
    );
    expect(find.byType(AlertDialog), findsNothing);
  }, variant: ios);

  for (final camera in [true, false]) {
    final action = camera ? 'Take photo' : 'Choose from library';
    testWidgets('$action cleans its preview copy and image cache', (
      tester,
    ) async {
      final file = _receiptFixture();
      final provider = FileImage(file);
      await precacheTestImage(provider);
      await _pumpPicker(tester, (source) async {
        expect(source, camera ? ImageSource.camera : ImageSource.gallery);
        return XFile(file.path);
      });
      await _pick(tester, action);
      expect(find.text('Receipt selected'), findsOneWidget);
      expect(find.image(provider), findsOneWidget);
      expect(file.existsSync(), isTrue);
      expect(imageCache.containsKey(provider), isTrue);
      await tester.tap(find.text(camera ? 'Close' : 'Enter manually'));
      await tester.pumpAndSettle();
      expect(file.existsSync(), isFalse);
      expect(imageCache.containsKey(provider), isFalse);
    }, variant: ios);
  }

  testWidgets('receipt copy is removed if picker returns after disposal', (
    tester,
  ) async {
    final file = _receiptFixture();
    final selection = Completer<XFile?>();
    await _pumpPicker(tester, (_) => selection.future);
    await _pick(tester, 'Choose from library');
    await tester.pumpWidget(const SizedBox.shrink());
    selection.complete(XFile(file.path));
    await tester.pump();
    expect(file.existsSync(), isFalse);
  }, variant: ios);

  testWidgets('never deletes an original or a link to it', (tester) async {
    final original = _receiptFixture(name: 'original.png');
    final link = Link('${original.parent.path}/image_picker_link.png')
      ..createSync(original.path);
    final paths = [original.path, link.path];
    await _pumpPicker(tester, (_) async => XFile(paths.removeAt(0)));
    for (final path in [original.path, link.path]) {
      await precacheTestImage(FileImage(File(path)));
      await _pick(tester, 'Choose from library');
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(original.existsSync(), isTrue);
      expect(link.existsSync(), isTrue);
    }
  }, variant: ios);

  testWidgets(
    'keeps add action visible, shows a top success animation, and syncs pages',
    (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = InMemoryLedgerRepository();

      await tester.pumpWidget(
        DailyLedgerApp(repository: repository, locale: const Locale('zh')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('save-transaction')).hitTestable(),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AnimatedOpacity>(find.byKey(const Key('saved-banner')))
            .opacity,
        0,
      );

      for (final key in ['1', '9', '.', '0', 'backspace']) {
        expect(find.byKey(Key('keypad-$key')).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.byKey(const Key('keypad-1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('save-transaction')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));

      expect(repository.items, hasLength(1));
      expect(find.byType(SnackBar), findsNothing);
      expect(
        tester
            .widget<AnimatedSlide>(find.byKey(const Key('saved-banner-slide')))
            .offset,
        Offset.zero,
      );
      expect(
        tester
            .widget<AnimatedOpacity>(find.byKey(const Key('saved-banner')))
            .opacity,
        1,
      );

      await tester.pump(const Duration(milliseconds: 319));
      expect(
        tester
            .widget<AnimatedOpacity>(find.byKey(const Key('saved-banner')))
            .opacity,
        1,
      );
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 180));
      expect(
        tester
            .widget<AnimatedSlide>(find.byKey(const Key('saved-banner-slide')))
            .offset,
        const Offset(0, -1.5),
      );
      expect(
        tester
            .widget<AnimatedOpacity>(find.byKey(const Key('saved-banner')))
            .opacity,
        0,
      );

      await tester.tap(find.text('明细'));
      await tester.pumpAndSettle();
      expect(find.text('-\$1.00'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('报告'));
      await tester.pumpAndSettle();
      expect(find.text('-\$1.00'), findsOneWidget);
      expect(find.text('\$1'), findsWidgets);
      expect(find.text('餐饮'), findsWidgets);
    },
  );

  testWidgets('saves the selected category and note once while writing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _DelayedRepository();
    await tester.pumpWidget(
      DailyLedgerApp(repository: repository, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('entry-date')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-transport')));
    await tester.tap(find.byKey(const Key('entry-note')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '  Bus fare  ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Bus fare'), findsOneWidget);

    for (final key in ['2', '4', '.', '8', '1', 'backspace', '0', '9']) {
      await tester.tap(find.byKey(Key('keypad-$key')));
      await tester.pump();
    }
    expect(find.text(r'$24.80'), findsOneWidget);
    final save = find.byKey(const Key('save-transaction'));
    await tester.tap(save);
    await tester.tap(save);
    await tester.pump();
    expect(repository.insertCount, 1);
    repository.write.complete();
    await tester.pumpAndSettle();

    final item = repository.items.single;
    expect(item.amountCents, 2480);
    expect(item.category, ExpenseCategory.transport);
    expect(item.note, 'Bus fare');
    expect(find.text('Bus fare'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });

  testWidgets('rejects zero and records income under the income category', (
    tester,
  ) async {
    final repository = InMemoryLedgerRepository();
    await tester.pumpWidget(
      DailyLedgerApp(repository: repository, locale: const Locale('zh')),
    );
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('save-transaction'));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.items, isEmpty);
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('income-type')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-income')), findsOneWidget);
    await tester.tap(find.byKey(const Key('keypad-2')));
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.items.single.type, TransactionType.income);
    expect(repository.items.single.category, ExpenseCategory.income);
    expect(find.byKey(const Key('category-food')), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });
}

File _receiptFixture({String name = 'image_picker_receipt.png'}) {
  final dir = Directory.systemTemp.createTempSync('ledger-receipt-');
  addTearDown(() => dir.deleteSync(recursive: true));
  return File('${dir.path}/$name')..writeAsBytesSync(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
  );
}

Future<void> _pumpPicker(
  WidgetTester tester,
  Future<XFile?> Function(ImageSource) pick,
) async {
  final controller = LedgerController(InMemoryLedgerRepository());
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: EntryPage(
          controller: controller,
          imagePicker: _Picker(pick),
          onSettings: () {},
          onDetails: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String action) async {
  await tester.tap(find.byKey(const Key('receipt-photo-button')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(action));
  await tester.pumpAndSettle();
}

class _Picker extends ImagePicker {
  _Picker(this.pick);
  final Future<XFile?> Function(ImageSource) pick;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) {
    expect(requestFullMetadata, isFalse);
    return pick(source);
  }
}

class _DelayedRepository extends InMemoryLedgerRepository {
  final write = Completer<void>();
  int insertCount = 0;

  @override
  Future<LedgerTransaction> insert(LedgerTransaction transaction) async {
    insertCount++;
    await write.future;
    return super.insert(transaction);
  }
}
