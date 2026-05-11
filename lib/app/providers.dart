import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';

/// Single shared HTTP client for the whole app. Defined here (rather than
/// inside a feature folder) because multiple features rely on it and we
/// want a single connection pool / timeout policy across the app.
///
/// Overridden in main.dart so the actual `http.Client` lifecycle is owned
/// by the bootstrap rather than Riverpod's lazy-init.
final apiClientProvider = Provider<ApiClient>((ref) {
  throw UnimplementedError(
    'apiClientProvider must be overridden in main.dart',
  );
});
