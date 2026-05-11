import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../data/stories_repository.dart';
import '../domain/story.dart';
import '../domain/story_type.dart';
import 'stories_state.dart';

/// First batch is small so the user sees content within a second even on
/// slow connections; subsequent pages bump up since by then they're
/// scrolling and we have headroom.
const int _firstPageSize = 10;
const int _pageSize = 20;

/// Family-keyed feed controller — one instance per [StoryType], so switching
/// tabs preserves scroll position and already-loaded items in memory.
class StoriesNotifier extends StateNotifier<StoriesState> {
  StoriesNotifier(this._repo, this._type) : super(const StoriesState()) {
    _loadInitial();
  }

  final StoriesRepository _repo;
  final StoryType _type;

  // Use debugPrint (which goes straight to stdout that Flutter forwards)
  // rather than developer.log — the latter can be silently dropped by IDE
  // run consoles in bursty log scenarios, which is exactly when we need
  // visibility most.
  void _log(String msg) => debugPrint('[Stories][${_type.label}] $msg');

  Future<void> _loadInitial() async {
    _log('_loadInitial: start');
    state = state.copyWith(initialLoading: true, error: null);
    try {
      _log('_loadInitial: awaiting fetchStoryIds');
      final ids = await _repo.fetchStoryIds(_type);
      _log('_loadInitial: got ${ids.length} ids (first=${ids.isEmpty ? "-" : ids.first})');
      if (!mounted) {
        _log('_loadInitial: unmounted after ids — aborting');
        return;
      }
      final pageEnd = math.min(_firstPageSize, ids.length);
      final pageIds = ids.sublist(0, pageEnd);
      _log('_loadInitial: firing $pageEnd parallel item fetches: $pageIds');

      final ordered = List<Story?>.filled(pageEnd, null);
      final filled = List<bool>.filled(pageEnd, false);

      Future<void> handle(int idx) async {
        _log('handle($idx): starting fetchItem(${pageIds[idx]})');
        Story? story;
        try {
          story = await _repo.fetchItem(pageIds[idx]);
          _log('handle($idx): fetchItem returned ${story == null ? "null" : "story[id=${story.id}, title=\"${story.title}\"]"}');
        } catch (e) {
          _log('handle($idx): fetchItem(${pageIds[idx]}) threw $e');
          story = null;
        }
        if (!mounted) {
          _log('handle($idx): unmounted before flush');
          return;
        }
        ordered[idx] = story;
        filled[idx] = true;
        _flush(ids, ordered, filled, pageEnd);
      }

      await Future.wait(
        <Future<void>>[for (var i = 0; i < pageEnd; i++) handle(i)],
      );

      _log('_loadInitial: all item fetches complete');
      if (!mounted) return;
      _flush(ids, ordered, filled, pageEnd, finalFlush: true);
    } on ApiException catch (e) {
      _log('_loadInitial: ApiException: ${e.message}');
      if (!mounted) return;
      state = state.copyWith(initialLoading: false, error: e.message);
    } catch (e, st) {
      _log('_loadInitial: unexpected error: $e\n$st');
      if (!mounted) return;
      state = state.copyWith(initialLoading: false, error: e.toString());
    }
  }

  /// Recomputes the visible list from [ordered] and [filled] and pushes the
  /// new state. We stop at the first not-yet-filled slot to preserve HN's
  /// rank ordering — items never shuffle once visible.
  void _flush(
    List<int> ids,
    List<Story?> ordered,
    List<bool> filled,
    int pageEnd, {
    bool finalFlush = false,
  }) {
    final visible = <Story>[];
    for (var j = 0; j < pageEnd; j++) {
      if (!filled[j] && !finalFlush) break;
      final s = ordered[j];
      if (s == null) continue;
      if (s.deleted || s.dead) continue;
      visible.add(s);
    }
    final stillLoading = !finalFlush && visible.isEmpty;
    _log(
      '_flush: visible=${visible.length}/$pageEnd '
      'stillLoading=$stillLoading finalFlush=$finalFlush',
    );
    state = state.copyWith(
      allIds: ids,
      items: visible,
      loadedCount: pageEnd,
      initialLoading: stillLoading,
      error: null,
    );
  }

  Future<void> refresh() async {
    if (state.refreshing) return;
    state = state.copyWith(refreshing: true, error: null);
    try {
      final ids = await _repo.refreshIds(_type);
      final pageEnd = math.min(_firstPageSize, ids.length);
      final items = await _repo.fetchItems(ids.sublist(0, pageEnd));
      if (!mounted) return;
      state = state.copyWith(
        allIds: ids,
        items: items,
        loadedCount: pageEnd,
        refreshing: false,
        initialLoading: false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      state = state.copyWith(refreshing: false, error: e.message);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(refreshing: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.loadingMore || !state.hasMore || state.initialLoading) return;
    state = state.copyWith(loadingMore: true);
    final start = state.loadedCount;
    final end = math.min(start + _pageSize, state.allIds.length);
    final pageIds = state.allIds.sublist(start, end);
    try {
      final more = await _repo.fetchItems(pageIds);
      if (!mounted) return;
      state = state.copyWith(
        items: <Story>[...state.items, ...more],
        loadedCount: end,
        loadingMore: false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      state = state.copyWith(loadingMore: false, error: e.message);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(loadingMore: false, error: e.toString());
    }
  }

  /// Used by the error view's "Retry" button when the initial load failed.
  Future<void> retry() => _loadInitial();
}

final storiesProvider = StateNotifierProvider.family
    .autoDispose<StoriesNotifier, StoriesState, StoryType>((ref, type) {
  // Keep tab state alive for two minutes after the user switches away —
  // switching back to "Top" shouldn't refetch the front page.
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() {
    timer?.cancel();
    timer = Timer(const Duration(minutes: 2), link.close);
  });
  ref.onResume(() {
    timer?.cancel();
  });
  ref.onDispose(() {
    timer?.cancel();
  });
  return StoriesNotifier(ref.watch(storiesRepositoryProvider), type);
});
