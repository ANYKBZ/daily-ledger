// Run with Dart 3.9 or newer. See README.md for TLS and secret configuration.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _limit = 256 * 1024;

Future<Object?> _json(Stream<List<int>> source) async {
  final bytes = <int>[];
  await for (final chunk in source) {
    if (bytes.length + chunk.length > _limit) throw const FormatException();
    bytes.addAll(chunk);
  }
  return jsonDecode(utf8.decode(bytes));
}

/// Rebuild the body from an allowlist; client instructions cannot change
/// the destination, model, system prompt, tools, or token budget.
List<Map<String, String>> parseMessages(Object? body) {
  if (body is! Map || body['messages'] is! List) throw const FormatException();
  final messages = body['messages'] as List;
  if (messages.length.isEven || messages.length > 13) {
    throw const FormatException();
  }
  return [
    for (final (index, message) in messages.indexed)
      if (message case {'role': String role, 'content': String content}
          when role == (index.isEven ? 'user' : 'assistant') &&
              content.trim().isNotEmpty &&
              content.length <= 8000)
        {'role': role, 'content': content}
      else
        throw const FormatException(),
  ];
}

class _Proxy {
  _Proxy(this.token, this.apiKey, this.model);
  final String token;
  final String apiKey;
  final String model;
  final _requests = <DateTime>[];

  bool _allow() {
    final now = DateTime.now();
    _requests.removeWhere((t) => now.difference(t).inSeconds >= 60);
    if (_requests.length >= 10) return false;
    _requests.add(now);
    return true;
  }

  Future<String?> _forward(
    HttpClient client,
    List<Map<String, String>> messages,
  ) async {
    final request = await client.postUrl(
      Uri.https('api.meta.ai', '/v1/chat/completions'),
    );
    request.followRedirects = false;
    request.headers
      ..set(HttpHeaders.authorizationHeader, 'Bearer $apiKey')
      ..contentType = ContentType.json;
    request.add(
      utf8.encode(
        jsonEncode({
          'model': model,
          'max_tokens': 1024,
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are Muse in Daily Ledger. Reply concisely in the user’s language. '
                  'You cannot see or edit the ledger. Never invent transactions or totals. '
                  'Monthly totals can be queried on device with Muse ledger access enabled.',
            },
            ...messages,
          ],
        }),
      ),
    );
    final response = await request.close();
    if (response.statusCode == 429) return null;
    if (response.statusCode != 200) throw const FormatException();
    if (await _json(response) case {
      'choices': [{'message': {'content': String reply}}, ...],
    } when reply.trim().isNotEmpty && reply.length <= 8000) {
      return reply;
    }
    throw const FormatException();
  }

  Future<void> handle(HttpRequest request) async {
    final response = request.response;
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    try {
      if (request.method != 'POST' || request.uri.path != '/chat') {
        response.statusCode = 404;
        return;
      }
      if (request.headers.value(HttpHeaders.authorizationHeader) !=
          'Bearer $token') {
        response.statusCode = 401;
        return;
      }
      if (!_allow()) {
        response.statusCode = 429;
        return;
      }
      if (request.headers.contentType?.mimeType != 'application/json' ||
          request.contentLength > _limit) {
        response.statusCode = 400;
        return;
      }
      final messages = parseMessages(
        await _json(request).timeout(const Duration(seconds: 5)),
      );
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8);
      try {
        final reply = await _forward(
          client,
          messages,
        ).timeout(const Duration(seconds: 35));
        if (reply == null) {
          response.statusCode = 429;
          return;
        }
        response.headers.contentType = ContentType.json;
        response.add(utf8.encode(jsonEncode({'reply': reply})));
      } on Exception {
        response.statusCode = 502;
      } finally {
        client.close(force: true);
      }
    } on Exception {
      response.statusCode = 400;
    } finally {
      await response.close();
    }
  }
}

Future<void> main() async {
  final env = Platform.environment;
  final token = env['MUSE_PROXY_TOKEN'] ?? '';
  final key = env['META_API_KEY'] ?? '';
  if (token.length < 32 || key.isEmpty || token == key) {
    stderr.writeln(
      'Set META_API_KEY and an independent MUSE_PROXY_TOKEN (32+ characters).',
    );
    exitCode = 64;
    return;
  }
  final proxy = _Proxy(token, key, env['META_MUSE_MODEL'] ?? 'muse-spark-1.3');
  final server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    int.parse(env['PORT'] ?? '8787'),
  );
  stdout.writeln('Muse proxy listening on loopback port ${server.port}');
  await for (final request in server) {
    unawaited(
      proxy.handle(request).catchError((Object _) {
        // Do not log credentials, message bodies or upstream diagnostics.
      }),
    );
  }
}
