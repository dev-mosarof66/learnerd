import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// An error from the LearNerd API, or no answer at all (`status` 0).
class ApiException implements Exception {
  const ApiException(this.status, this.code, this.message);

  final int status;

  /// Stable code from the API, e.g. "rate_limited", or "offline" / "timeout".
  final String code;

  /// A sentence safe to show the learner.
  final String message;

  @override
  String toString() => 'ApiException($status $code: $message)';
}

/// Talks to the LearNerd API: JSON in, the `data` of `{ data, meta }` out.
///
/// The base URL comes from `--dart-define=API_URL=...`. The default suits a
/// phone on USB with `adb reverse tcp:3000 tcp:3000`.
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl}) : _http = client ?? http.Client(), baseUrl = baseUrl ?? defaultBaseUrl;

  static const defaultBaseUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:3000/api/v1');
  static const _timeout = Duration(seconds: 20);

  final http.Client _http;
  final String baseUrl;

  Future<dynamic> get(String path, {Map<String, String> headers = const {}}) => _send('GET', path, headers: headers);

  Future<dynamic> post(String path, {Object? body, Map<String, String> headers = const {}}) =>
      _send('POST', path, body: body, headers: headers);

  Future<dynamic> patch(String path, {Object? body, Map<String, String> headers = const {}}) =>
      _send('PATCH', path, body: body, headers: headers);

  Future<dynamic> put(String path, {Object? body, Map<String, String> headers = const {}}) =>
      _send('PUT', path, body: body, headers: headers);

  Future<dynamic> delete(String path, {Map<String, String> headers = const {}}) => _send('DELETE', path, headers: headers);

  /// An absolute URL for a server path such as `/audio/listening/pr-l-01.mp3` (outside `/api/v1`).
  Uri resolve(String path) {
    final base = Uri.parse(baseUrl);
    return path.startsWith('/') ? base.replace(path: path, query: null) : Uri.parse(path);
  }

  /// POSTs JSON and returns the raw response body (audio), or null on any failure.
  Future<Uint8List?> postForBytes(String path, {Object? body, Duration timeout = _timeout}) async {
    try {
      final res = await _http
          .post(Uri.parse('$baseUrl$path'), headers: {'content-type': 'application/json', 'accept': 'audio/*'}, body: jsonEncode(body))
          .timeout(timeout);
      return res.statusCode == 200 && res.bodyBytes.isNotEmpty ? res.bodyBytes : null;
    } catch (_) {
      return null;
    }
  }

  Future<dynamic> _send(String method, String path, {Object? body, Map<String, String> headers = const {}}) async {
    final req = http.Request(method, Uri.parse('$baseUrl$path'))..headers.addAll({'accept': 'application/json', ...headers});
    if (body != null) {
      req.headers['content-type'] = 'application/json';
      req.body = jsonEncode(body);
    }

    final http.Response res;
    try {
      res = await http.Response.fromStream(await _http.send(req).timeout(_timeout));
    } on TimeoutException {
      throw const ApiException(0, 'timeout', 'LearNerd is taking too long to answer. Try again.');
    } on Exception {
      throw const ApiException(0, 'offline', "Can't reach LearNerd. Check your connection and try again.");
    }

    final Object? json;
    try {
      json = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    } on FormatException {
      throw ApiException(res.statusCode, 'bad_response', 'Something went wrong. Try again.');
    }
    if (res.statusCode >= 400) {
      final error = json is Map ? json['error'] : null;
      throw ApiException(
        res.statusCode,
        error is Map ? '${error['code']}' : 'error',
        error is Map ? '${error['message']}' : 'Something went wrong. Try again.',
      );
    }
    return json is Map ? json['data'] : null;
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
