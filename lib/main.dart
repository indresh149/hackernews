import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/network/api_client.dart';
import 'features/bookmarks/data/bookmarks_storage.dart';
import 'features/stories/data/hn_api_datasource.dart';

/// Entry point.
///
/// We resolve all "must-be-ready-on-first-frame" dependencies before
/// `runApp` so the rest of the app can read them synchronously through
/// Riverpod overrides — no `FutureBuilder<SharedPreferences>` wrapping
/// the whole tree, no late-init pitfalls.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  final prefs = await SharedPreferences.getInstance();
  final apiClient = ApiClient();

  runApp(
    ProviderScope(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(prefs),
        apiClientProvider.overrideWithValue(apiClient),
        hnApiDataSourceProvider.overrideWithValue(HnApiDataSource(apiClient)),
      ],
      child: const HackerNewsApp(),
    ),
  );
}
