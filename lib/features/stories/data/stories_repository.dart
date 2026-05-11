import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/in_memory_cache.dart';
import '../domain/story.dart';
import '../domain/story_type.dart';
import 'hn_api_datasource.dart';

/// Sole entry point that the presentation layer uses to talk to HN.
///
/// Owns the per-item TTL cache and the per-type "story id list" cache,
/// turning a chatty API into something we can navigate without
/// re-fetching the same item three times in one session.
class StoriesRepository {
  StoriesRepository(this._dataSource);

  final HnApiDataSource _dataSource;

  /// Item payloads change rarely once a story stops being on the front page,
  /// so a 5-minute TTL is plenty.
  final InMemoryCache<int, Story?> _itemCache =
      InMemoryCache<int, Story?>(ttl: const Duration(minutes: 5));

  /// The id-list endpoints update every minute or so on HN's side. A short
  /// TTL means quick "back" navigation between tabs feels instant while
  /// a manual pull-to-refresh still bypasses the cache (see [refreshIds]).
  final InMemoryCache<StoryType, List<int>> _idsCache =
      InMemoryCache<StoryType, List<int>>(ttl: const Duration(seconds: 90));

  Future<List<int>> fetchStoryIds(StoryType type) async {
    debugPrint('[Repo] fetchStoryIds(${type.label}): entering cache');
    final result = await _idsCache.getOrLoad(
      type,
      () => _dataSource.fetchStoryIds(type),
    );
    debugPrint(
      '[Repo] fetchStoryIds(${type.label}): cache returned ${result.length} ids',
    );
    return result;
  }

  Future<List<int>> refreshIds(StoryType type) async {
    _idsCache.invalidate(type);
    return fetchStoryIds(type);
  }

  Future<Story?> fetchItem(int id) {
    return _itemCache.getOrLoad(id, () => _dataSource.fetchItem(id));
  }

  /// Fetches every id in [ids] in parallel and returns them in input order,
  /// preserving the front-page ranking. Deleted/dead items are filtered out.
  ///
  /// Individual failures are swallowed and treated as missing items, so one
  /// slow or failed request can't block the whole page load.
  Future<List<Story>> fetchItems(List<int> ids) async {
    if (ids.isEmpty) return const <Story>[];
    final stories = await Future.wait(
      ids.map((id) => fetchItem(id).catchError((Object _) => null)),
    );
    return <Story>[
      for (final s in stories)
        if (s != null && !s.deleted && !s.dead) s,
    ];
  }
}

final storiesRepositoryProvider = Provider<StoriesRepository>((ref) {
  return StoriesRepository(ref.watch(hnApiDataSourceProvider));
});
