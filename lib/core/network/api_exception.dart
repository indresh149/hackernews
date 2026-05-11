/// Domain-level exception thrown by the API layer.
///
/// Carries a user-presentable [message] plus the optional underlying
/// [statusCode] and [cause] so the UI can branch on transport failures vs.
/// HTTP errors without leaking implementation details.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.cause});

  factory ApiException.network(Object cause) => ApiException(
        'No internet connection. Please check your network and try again.',
        cause: cause,
      );

  factory ApiException.timeout() =>
      ApiException('Request timed out. Try again in a moment.');

  factory ApiException.server(int statusCode) => ApiException(
        'Hacker News is having trouble responding (HTTP $statusCode).',
        statusCode: statusCode,
      );

  factory ApiException.parse(Object cause) => ApiException(
        'Could not understand the response from Hacker News.',
        cause: cause,
      );

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'ApiException($message, status=$statusCode)';
}
