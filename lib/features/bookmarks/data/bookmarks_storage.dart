import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's bookmarked story ids in [SharedPreferences].
///
/// Storage shape: a single key `bookmarks.ids` holding a list of stringified
/// integer ids. Order is most-recent-first so the dedicated bookmarks page
/// can render without sorting.
class BookmarksStorage {
  BookmarksStorage(this._prefs);

  static const String _key = 'bookmarks.ids';
  final SharedPreferences _prefs;

  List<int> read() {
    final raw = _prefs.getStringList(_key) ?? const <String>[];
    return raw
        .map(int.tryParse)
        .whereType<int>()
        .toList(growable: false);
  }

  Future<void> write(List<int> ids) async {
    await _prefs.setStringList(
      _key,
      ids.map((id) => id.toString()).toList(growable: false),
    );
  }
}

/// Wired in main.dart with the resolved [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main.dart',
  );
});

final bookmarksStorageProvider = Provider<BookmarksStorage>((ref) {
  return BookmarksStorage(ref.watch(sharedPreferencesProvider));
});
