import '../domain/story.dart';

/// Snapshot of one feed (Top / New / Best / Ask / Show / Jobs).
///
/// Designed as a single immutable bag so the UI can `select` individual
/// fields and rebuild precisely. The notifier owns lifecycle transitions
/// (loading vs. loadingMore vs. refreshing) — the view is purely
/// declarative on top of this state.
class StoriesState {
  const StoriesState({
    this.allIds = const <int>[],
    this.items = const <Story>[],
    this.loadedCount = 0,
    this.initialLoading = true,
    this.loadingMore = false,
    this.refreshing = false,
    this.error,
  });

  final List<int> allIds;
  final List<Story> items;
  final int loadedCount;
  final bool initialLoading;
  final bool loadingMore;
  final bool refreshing;
  final String? error;

  bool get hasMore => loadedCount < allIds.length;

  bool get isEmpty =>
      !initialLoading && !refreshing && items.isEmpty && error == null;

  StoriesState copyWith({
    List<int>? allIds,
    List<Story>? items,
    int? loadedCount,
    bool? initialLoading,
    bool? loadingMore,
    bool? refreshing,
    Object? error = _sentinel,
  }) {
    return StoriesState(
      allIds: allIds ?? this.allIds,
      items: items ?? this.items,
      loadedCount: loadedCount ?? this.loadedCount,
      initialLoading: initialLoading ?? this.initialLoading,
      loadingMore: loadingMore ?? this.loadingMore,
      refreshing: refreshing ?? this.refreshing,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

const Object _sentinel = Object();
