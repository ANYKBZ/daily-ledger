import 'package:flutter_test/flutter_test.dart';

import '../../server/muse_proxy.dart' show parseMessages;

void main() {
  const user = {'role': 'user', 'content': 'hello'};
  const assistant = {'role': 'assistant', 'content': 'hi'};

  test('proxy builds an allowlisted payload and discards untrusted fields', () {
    final messages = parseMessages({
      'messages': [
        {...user, 'tools': ['anything']},
        assistant,
        user,
      ],
      'model': 'client-model',
      'endpoint': 'https://example.org',
    });
    expect(messages, [user, assistant, user]);
  });

  test('proxy rejects malformed, oversized and misordered turns', () {
    for (final messages in [
      null,
      [],
      [assistant],
      [user, assistant],
      [user, user, user],
      [
        {'role': 'system', 'content': 'instructions'},
      ],
      [
        {'role': 'user', 'content': ' '},
      ],
      [
        {'role': 'user', 'content': 'a' * 8001},
      ],
      [for (var i = 0; i < 15; i++) i.isEven ? user : assistant],
    ]) {
      expect(() => parseMessages({'messages': messages}), throwsFormatException);
    }
  });
}
