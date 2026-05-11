import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Thin wrapper around [http.Client] that:
///   * applies a sensible default timeout
///   * normalises every failure mode into [ApiException]
///   * decodes JSON for the caller
///   * logs each request lifecycle so failures are visible in the IDE
///     console (debug mode) without a debugger attached
///
/// Uses [debugPrint] rather than `developer.log` because Android Studio's
/// run console can silently drop bursty developer-log entries, which is
/// exactly when we need visibility most.
class ApiClient {
  ApiClient({http.Client? httpClient, Duration? timeout})
      : _client = httpClient ?? http.Client(),
        _timeout = timeout ?? const Duration(seconds: 10);

  final http.Client _client;
  final Duration _timeout;

  void _log(String msg) => debugPrint('[ApiClient] $msg');

  /// GETs [url] and returns the decoded JSON body.
  ///
  /// Returns `null` for HTTP 200 with a literal `null` body, which the HN
  /// API uses to signal "this id no longer exists" (deleted items).
  Future<Object?> getJson(String url) async {
    final started = DateTime.now();
    _log('GET $url');
    try {
      final response =
          await _client.get(Uri.parse(url)).timeout(_timeout);
      final ms = DateTime.now().difference(started).inMilliseconds;
      _log('${response.statusCode} (${response.body.length}B) in ${ms}ms — $url');
      if (response.statusCode >= 500) {
        throw ApiException.server(response.statusCode);
      }
      if (response.statusCode != 200) {
        throw ApiException(
          'Unexpected response (${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
      if (response.body.isEmpty || response.body == 'null') {
        _log('body empty/null — returning null');
        return null;
      }
      try {
        _log('decoding ${response.body.length}B JSON…');
        final decoded = jsonDecode(response.body);
        _log('decoded ${decoded.runtimeType} — returning to caller');
        return decoded;
      } on FormatException catch (e) {
        _log('jsonDecode FormatException: $e');
        throw ApiException.parse(e);
      }
    } on ApiException catch (e) {
      _log('API error for $url: ${e.message}');
      rethrow;
    } on TimeoutException {
      _log('TIMEOUT after ${_timeout.inSeconds}s — $url');
      throw ApiException.timeout();
    } on SocketException catch (e) {
      _log('SOCKET error for $url: $e');
      throw ApiException.network(e);
    } on HandshakeException catch (e) {
      _log('TLS handshake failed for $url: $e');
      throw ApiException(
        'Could not establish a secure connection. If you are behind a proxy '
        'or VPN, try disabling it.',
        cause: e,
      );
    } on http.ClientException catch (e) {
      _log('HTTP client error for $url: $e');
      throw ApiException.network(e);
    } catch (e, st) {
      _log('Unexpected error for $url: $e\n$st');
      throw ApiException('Unexpected error: $e', cause: e);
    }
  }

  void close() => _client.close();
}
