import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shou_zhi_ben/l10n/generated/app_localizations_zh.dart';
import 'package:shou_zhi_ben/models/ledger_transaction.dart';
import 'package:shou_zhi_ben/services/muse_client.dart';
import 'package:shou_zhi_ben/services/muse_totals.dart';

import '../../server/muse_proxy.dart' show parseMessages;
import '../support/in_memory_repository.dart';

void main() {
  test(
    'monthly answers follow categories across a calendar year boundary',
    () async {
      final repository = InMemoryLedgerRepository();
      final now = DateTime(2026, 1, 3);
      final last = DateTime(2025, 12, 2);
      final l = AppLocalizationsZh();
      for (final (category, date, amount) in [
        (ExpenseCategory.food, now, 48000),
        (ExpenseCategory.food, last, 54000),
        (ExpenseCategory.housing, now, 80000),
        (ExpenseCategory.transport, now, 32000),
      ]) {
        await repository.insert(
          LedgerTransaction(
            type: TransactionType.expense,
            amountCents: amount,
            category: category,
            date: date,
            note: 'private',
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
      final food = MuseTotals.parse('这个月餐饮花了多少？')!;
      final comparison = MuseTotals.parse('和上个月比呢？', followUpTo: food)!;
      final prior = MuseTotals.parse('上个月餐饮花了多少？')!;
      final priorRide = MuseTotals.parse('那交通呢？', followUpTo: prior)!;
      expect(await priorRide.answer(repository, l, now), contains('上月交通'));
      final transport = MuseTotals.parse('那交通呢？', followUpTo: comparison)!;
      expect(
        await food.answer(repository, l, now),
        r'本月餐饮花了 $480.00，占当月支出的 30%。',
      );
      expect(
        await comparison.answer(repository, l, now),
        r'餐饮上月为 $540.00，本月为 $480.00。本月少了 $60.00。',
      );
      expect(
        await transport.answer(repository, l, now),
        r'本月交通花了 $320.00，占当月支出的 20%。',
      );
      expect(MuseTotals.parse('昨天餐饮花了多少？'), isNull);
      expect(MuseTotals.parse('How much did I spend in July?'), isNull);
      expect(
        MuseTotals.parse('How much did I spend on food this month?'),
        isNotNull,
      );
      expect(
        MuseTotals.parse(
          'How does that compare with last month?',
          followUpTo: food,
        ),
        isNotNull,
      );
      repository.items.clear();
      expect(
        await comparison.answer(repository, l, now),
        l.museNoData(l.museCurrentMonth),
      );
    },
  );

  test('rejects invalid proxy URLs and missing configuration', () async {
    for (final url in [
      '',
      'http://example.org',
      'https://api.meta.ai',
      'https://example.org/?secret=x',
    ]) {
      final client = MuseClient(url: url);
      expect(client.endpoint, isNull);
      await expectLater(
        client.ask(question: 'hello', token: 'test', onlineHistory: []),
        throwsA(MuseFailure.unconfigured),
      );
    }
  });

  test(
    'proxy payload contains only recent turns and does not follow redirects',
    () async {
      final client = MuseClient(
        url: 'https://proxy.example.org/chat',
        createClient: () => MockClient((request) async {
          expect(request.followRedirects, isFalse);
          expect(request.headers['Authorization'], 'Bearer test');
          final messages = parseMessages(jsonDecode(request.body));
          expect(messages, hasLength(13));
          expect(messages.first, {'role': 'user', 'content': 'q1'});
          expect(messages.last, {'role': 'user', 'content': '你好'});
          return http.Response.bytes(utf8.encode('{"reply":"收到"}'), 200);
        }),
      );
      final result = await client.ask(
        question: '你好',
        token: 'test',
        onlineHistory: [
          for (var i = 0; i < 7; i++) (question: 'q$i', answer: 'a$i'),
        ],
      );
      expect(result, '收到');
      for (final role in ['assistant', 'system', 'tool']) {
        expect(
          () => parseMessages({
            'messages': [
              {'role': role, 'content': 'hello'},
            ],
          }),
          throwsFormatException,
        );
      }
    },
  );
}
