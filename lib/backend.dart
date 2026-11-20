// The app's two SDK clients. Both talk to agent.ippo.one / app.ippo.one through the backend, so no API key
// ships in the APK (an APK can be unpacked; a key in it is a key anyone has).
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:ippo_agents/ippo_agents.dart';
import 'package:ippo_loanpilot/ippo_loanpilot.dart';

import 'config.dart';

/// Voice calls: connect directly to agent.ippo.one (demo `/live/connect` proxy bypassed).
/// Returns callId, livekitUrl, token, roomName for LiveKit join.
final agents = IppoAgents.tokenProvider((id, options) async {
  // Demo backend path (kept for reference):
  // final r = await NetLog.send(
  //   http.Request('POST', Uri.parse('$backendUrl/live/connect'))
  //     ..headers['content-type'] = 'application/json'
  //     ..body = '{}',
  // );
  final body = jsonEncode({
    'dynamicVariables': {'first_name': 'Mohan', 'scenario': 'aa'},
    'metadata': {'source': 'ippo-voice-demo'},
    ...?options?.toJson(),
  });
  final r = await NetLog.send(
    http.Request('POST', Uri.parse('$agentsBaseUrl/api/agents/$id/connect'))
      ..headers.addAll({
        'authorization': 'Bearer $agentsApiKey',
        'content-type': 'application/json',
      })
      ..body = body,
  );
  final j = (jsonDecode(r.body) as Map).cast<String, dynamic>();
  if (r.statusCode != 200) {
    throw Exception(j['error'] ?? j['message'] ?? 'Could not reach Ippo (${r.statusCode})');
  }
  // Map room → roomName if the API returns `room` instead of `roomName`.
  return ConnectResult.fromJson({
    ...j,
    'roomName': j['roomName'] ?? j['room'] ?? '',
  });
});

/// LoanPilot (ippo_loanpilot), pointed at the backend's /v1 proxy: it adds the lp_live_ key, allows only the
/// calls this app needs, and sets the applicant (name, mobile) itself. The SDK wants a token; a real app
/// would pass the borrower's session token here.
final loanpilot = LoanPilot(
  apiKey: 'app-session',
  httpClient: LoggingHttpClient(),
);

/// Console + optional backend trace for every HTTP call the app makes.
class NetLog {
  static const _maxBody = 800;

  static Future<http.Response> send(http.BaseRequest request, {http.Client? client}) async {
    final c = client ?? http.Client();
    final owned = client == null;
    final t0 = DateTime.now();
    final method = request.method;
    final url = request.url.toString();
    _out('→ $method $url', _requestBody(request));
    try {
      final streamed = await c.send(request);
      final res = await http.Response.fromStream(streamed);
      final ms = DateTime.now().difference(t0).inMilliseconds;
      _out('← $method $url  ${res.statusCode}  ${ms}ms', _clip(res.body));
      return res;
    } catch (e) {
      final ms = DateTime.now().difference(t0).inMilliseconds;
      _out('✗ $method $url  ${ms}ms', '$e');
      rethrow;
    } finally {
      if (owned) c.close();
    }
  }

  static void _out(String line, [String? detail]) {
    final msg = detail == null || detail.isEmpty ? line : '$line\n$detail';
    debugPrint('[net] $msg');
    // Don't POST /live/log for network noise — avoids recursion when Trace flushes.
    if (!line.contains('/live/log')) {
      Trace.log(line, detail == null || detail.isEmpty ? null : detail);
    }
  }

  static String? _requestBody(http.BaseRequest request) {
    if (request is http.Request && request.body.isNotEmpty) return _clip(request.body);
    if (request is http.MultipartRequest) {
      return 'multipart fields=${request.fields.keys.toList()} files=${request.files.map((f) => f.filename).toList()}';
    }
    return null;
  }

  static String _clip(String s) {
    final one = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (one.length <= _maxBody) return one;
    return '${one.substring(0, _maxBody)}…';
  }
}

/// Wraps [http.Client] so LoanPilot traffic shows up in [NetLog].
class LoggingHttpClient extends http.BaseClient {
  LoggingHttpClient([http.Client? inner]) : _inner = inner ?? http.Client();

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final t0 = DateTime.now();
    final method = request.method;
    final url = request.url.toString();
    NetLog._out('→ $method $url', NetLog._requestBody(request));
    try {
      final streamed = await _inner.send(request);
      final bytes = await streamed.stream.toBytes();
      final ms = DateTime.now().difference(t0).inMilliseconds;
      final body = utf8.decode(bytes, allowMalformed: true);
      NetLog._out('← $method $url  ${streamed.statusCode}  ${ms}ms', NetLog._clip(body));
      return http.StreamedResponse(
        Stream<List<int>>.fromIterable([bytes]),
        streamed.statusCode,
        contentLength: bytes.length,
        request: streamed.request,
        headers: streamed.headers,
        isRedirect: streamed.isRedirect,
        persistentConnection: streamed.persistentConnection,
        reasonPhrase: streamed.reasonPhrase,
      );
    } catch (e) {
      final ms = DateTime.now().difference(t0).inMilliseconds;
      NetLog._out('✗ $method $url  ${ms}ms', '$e');
      rethrow;
    }
  }

  @override
  void close() => _inner.close();
}

/// Call events go to the backend's log (logs/live.log, tagged [app]), next to its SDK requests, so one file
/// shows the whole call.
class Trace {
  static final _queue = <Map<String, dynamic>>[];
  static Timer? _flush;

  static void log(String what, [Object? data]) {
    _queue.add(
        {'what': what, if (data != null) 'data': data, 't': DateTime.now().millisecondsSinceEpoch});
    _flush ??= Timer(const Duration(milliseconds: 300), () {
      final events = List.of(_queue);
      _queue.clear();
      _flush = null;
      // Logging must never crash the app (offline / wrong BACKEND_URL / backend down).
      unawaited(() async {
        try {
          await http.post(
            Uri.parse('$backendUrl/live/log'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({'source': 'app', 'events': events}),
          );
        } catch (_) {}
      }());
    });
  }
}
