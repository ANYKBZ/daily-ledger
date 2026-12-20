import 'dart:convert';

import 'package:http/http.dart' as http;

enum MuseFailure { unconfigured, unauthorized, rateLimited, network }

typedef MuseTurn = ({String question, String answer});

/// This API deliberately has no ledger or local history parameter.
class MuseClient {
  const MuseClient({
    this.url = const String.fromEnvironment('MUSE_PROXY_URL'),
    this.createClient = http.Client.new,
  });

  final String url;
  final http.Client Function() createClient;

  Uri? get endpoint {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        RegExp(r'[\s\\@]').hasMatch(url) ||
        uri.host.contains('%') ||
        uri.port < 1 ||
        uri.port > 65535 ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.host.replaceFirst(RegExp(r'\.+$'), '') == 'api.meta.ai') {
      return null;
    }
    return uri;
  }

  Future<String> ask({
    required String question,
    required String token,
    required List<MuseTurn> onlineHistory,
  }) async {
    final uri = endpoint;
    if (uri == null) throw MuseFailure.unconfigured;
    final recent = onlineHistory.length <= 6
        ? onlineHistory
        : onlineHistory.sublist(onlineHistory.length - 6);
    final request = http.Request('POST', uri)
      ..followRedirects = false
      ..headers.addAll({
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=utf-8',
      })
      ..body = jsonEncode({
        'messages': [
          for (final turn in recent) ...[
            {'role': 'user', 'content': turn.question},
            {'role': 'assistant', 'content': turn.answer},
          ],
          {'role': 'user', 'content': question},
        ],
      });

    final client = createClient();
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 45));
      switch (response.statusCode) {
        case 401:
        case 403:
          throw MuseFailure.unauthorized;
        case 429:
          throw MuseFailure.rateLimited;
        case 200:
          final json = jsonDecode(utf8.decode(response.bodyBytes));
          if (json case {'reply': String reply} when reply.trim().isNotEmpty) {
            return reply.trim();
          }
      }
      throw MuseFailure.network;
    } on Exception {
      throw MuseFailure.network;
    } finally {
      client.close();
    }
  }
}
