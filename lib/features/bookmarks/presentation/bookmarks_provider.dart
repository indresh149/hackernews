import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/bookmarks_storage.dart';

/// Snapshot of the user's bookmarked story ids.
///
/// We expose the ids as a `Set` for O(1) membership checks (used inside the
/// list builder to render the bookmark icon state) and a `List` so the
/// bookmarks page can render them in insertion order.
class BookmarksState {
  const BookmarksState({this.order = const <int>[], this.ids = const <int>{}});

  final List<int> order;
  final Set<int> ids;

  BookmarksState copyWith({List<int>? order, Set<int>? ids}) =>
      BookmarksState(order: order ?? this.order, ids: ids ?? this.ids);
}

class BookmarksNotifier extends StateNotifier<BookmarksState> {
  BookmarksNotifier(this._storage) : super(const BookmarksState()) {
    final stored = _storage.read();
    state = BookmarksState(order: stored, ids: stored.toSet());
  }

  final BookmarksStorage _storage;

  Future<void> toggle(int id) async {
    final next = <int>[...state.order];
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.insert(0, id);
    }
    state = BookmarksState(order: next, ids: next.toSet());
    await _storage.write(next);
  }

  Future<void> remove(int id) async {
    if (!state.ids.contains(id)) return;
    final next = <int>[...state.order]..remove(id);
    state = BookmarksState(order: next, ids: next.toSet());
    await _storage.write(next);
  }

  Future<void> clear() async {
    state = const BookmarksState();
    await _storage.write(const <int>[]);
  }
}

final bookmarksProvider =
    StateNotifierProvider<BookmarksNotifier, BookmarksState>((ref) {
  return BookmarksNotifier(ref.watch(bookmarksStorageProvider));
});
