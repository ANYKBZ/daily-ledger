import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shou_zhi_ben/l10n/generated/app_localizations.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:shou_zhi_ben/pages/muse_page.dart';
import 'package:shou_zhi_ben/services/muse_client.dart';
import 'package:shou_zhi_ben/state/app_preferences.dart';
import 'package:shou_zhi_ben/state/ledger_controller.dart';

import '../support/in_memory_repository.dart';

class _TrackingRepository extends InMemoryLedgerRepository {
  int reads = 0;

  @override
  Future<List<LedgerTransaction>> transactionsForMonth(DateTime month) {
    reads++;
    return super.transactionsForMonth(month);
  }
}

void main() {
  testWidgets(
    'proxy changes persist only validated URLs and isolate each chat',
    (tester) async {
      final repository = _TrackingRepository();
      final controller = LedgerController(repository);
      final preferences = AppPreferences(repository)..language = 'en';
      addTearDown(controller.dispose);
      addTearDown(preferences.dispose);
      final firstReply = Completer<http.Response>();
      final requests = <http.Request>[];
      final client = MuseClient(
        url: '',
        createClient: () => MockClient((request) async {
          requests.add(request);
          if (requests.length == 1) return firstReply.future;
          return http.Response('{"reply":"Second reply"}', 200);
        }),
      );

      Future<void> showPage(AppPreferences prefs, MuseClient api) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MusePage(
                key: ObjectKey(prefs),
                controller: controller,
                allowSummary: false,
                onSettings: () {},
                preferences: prefs,
                client: api,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> openProxy() async {
        await tester.tap(find.byTooltip('Chat options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Private proxy URL'));
        await tester.pumpAndSettle();
      }

      Future<void> saveUrl(String url) async {
        await tester.enterText(find.byType(TextFormField), url);
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
      }

      Future<void> send(String text) async {
        await tester.enterText(find.byType(TextField), text);
        await tester.tap(find.byTooltip('Send'));
        await tester.pumpAndSettle();
      }

      Future<void> authenticate(String token) async {
        await tester.enterText(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          ),
          token,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Send'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      await showPage(preferences, client);
      await openProxy();
      for (final url in [
        'http://example.org/chat',
        'https://user:password@example.org/chat',
        'https://example.org/chat?token=private',
        'https://example.org/chat#private',
        'https://bad host/chat',
        'https://api.meta.ai/chat',
      ]) {
        await saveUrl(url);
        expect(find.textContaining('Enter an HTTPS proxy URL'), findsOneWidget);
        expect(preferences.museProxyUrl, isNull);
      }
      const first = 'https://first.example.org/chat';
      const second = 'https://second.example.org/chat';
      await saveUrl(first);
      await preferences.saved;
      expect(jsonDecode(repository.preferences!), {
        'language': 'en',
        'museProxyUrl': first,
      });

      await send('Old question');
      await authenticate('original-token');
      await tester.tap(find.byTooltip('Chat options'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester
            .widget<ListTile>(
              find.widgetWithText(ListTile, 'Private proxy URL'),
            )
            .enabled,
        isFalse,
      );
      await tester.binding.handlePopRoute();
      firstReply.complete(http.Response('{"reply":"Old answer"}', 200));
      await tester.pumpAndSettle();
      expect(requests.single.url.toString(), first);
      expect(requests.single.headers['Authorization'], 'Bearer original-token');
      expect(find.text('Old answer'), findsOneWidget);

      await openProxy();
      await saveUrl(second);
      expect(find.text('Old answer'), findsNothing);
      await send('New question');
      expect(find.textContaining('second.example.org'), findsOneWidget);
      expect(requests, hasLength(1));
      await authenticate('replacement-token');
      await tester.pumpAndSettle();
      expect(requests.last.url.toString(), second);
      expect(
        requests.last.headers['Authorization'],
        'Bearer replacement-token',
      );
      expect(jsonDecode(requests.last.body), {
        'messages': [
          {'role': 'user', 'content': 'New question'},
        ],
      });
      expect(jsonDecode(repository.preferences!), {
        'language': 'en',
        'museProxyUrl': second,
      });

      await openProxy();
      await tester.tap(find.text('Remove URL'));
      await tester.pumpAndSettle();
      expect(find.text('Second reply'), findsNothing);
      await preferences.saved;
      final reloaded = AppPreferences(repository);
      addTearDown(reloaded.dispose);
      await reloaded.load();
      expect(reloaded.museProxyUrl, isEmpty);
      await showPage(
        reloaded,
        MuseClient(url: first, createClient: client.createClient),
      );
      await send('No connection');
      expect(find.textContaining('Online chat isn’t configured'), findsWidgets);
      expect(requests, hasLength(2));
      expect(repository.reads, 0);
    },
  );

  testWidgets('ledger access is opt-in; retries never expose local answers', (
    tester,
  ) async {
    final repository = _TrackingRepository();
    final now = DateTime.now();
    await repository.insert(
      LedgerTransaction(
        type: TransactionType.expense,
        category: ExpenseCategory.food,
        amountCents: 12345,
        date: now,
        note: 'sensitive',
        createdAt: now,
        updatedAt: now,
      ),
    );
    final controller = LedgerController(repository);
    addTearDown(controller.dispose);
    final requests = <Map<String, dynamic>>[];
    final client = MuseClient(
      url: 'https://proxy.example.org/chat',
      createClient: () => MockClient((request) async {
        requests.add(jsonDecode(request.body) as Map<String, dynamic>);
        if (requests.length == 1) return http.Response('', 429);
        return http.Response('{"reply":"Hello!"}', 200);
      }),
    );
    Future<void> showPage(bool allow) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MusePage(
              controller: controller,
              allowSummary: allow,
              onSettings: () {},
              client: client,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> send(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
    }

    await showPage(false);
    await send('How much did I spend on food this month?');
    expect(repository.reads, 0);
    expect(requests, isEmpty);
    expect(
      find.textContaining('Ledger access is off', findRichText: true),
      findsWidgets,
    );

    await showPage(true);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(repository.reads, 1);
    expect(find.textContaining(r'$123.45', findRichText: true), findsWidgets);
    expect(requests, isEmpty);

    await send('Hi!');
    expect(requests, isEmpty);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'example-token',
    );
    await tester.tap(find.widgetWithText(TextButton, 'Send'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await send('How are you?');
    expect(requests, hasLength(3));
    expect(requests.first, requests[1]);
    expect(requests.last, {
      'messages': [
        {'role': 'user', 'content': 'Hi!'},
        {'role': 'assistant', 'content': 'Hello!'},
        {'role': 'user', 'content': 'How are you?'},
      ],
    });
    expect(repository.reads, 1);
    await showPage(false);
    expect(find.textContaining(r'$123.45', findRichText: true), findsNothing);

    await tester.tap(find.byTooltip('Chat options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Clear chat'));
    await tester.pumpAndSettle();
    expect(find.text('Ask Muse a question'), findsOneWidget);
    await send('Hi again');
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(requests, hasLength(3));
  });
}
