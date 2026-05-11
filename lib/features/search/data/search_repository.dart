import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../stories/domain/story.dart';

/// Wrapper over the public Algolia HN search index. The Firebase HN API
/// itself doesn't expose search, so Algolia is the canonical upgrade path.
///
/// Returns ranked [Story] objects so the search page can reuse the same
/// `StoryTile` widget as the home feed.
class SearchRepository {
  SearchRepository(this._client);

  final ApiClient _client;

  Future<List<Story>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const <Story>[];
    final url =
        'https://hn.algolia.com/api/v1/search?tags=story&query=${Uri.encodeQueryComponent(trimmed)}';
    final body = await _client.getJson(url);
    if (body is! Map) {
      throw ApiException.parse(
        'Search response was not an object: ${body.runtimeType}',
      );
    }
    final hits = body['hits'];
    if (hits is! List) return const <Story>[];
    return hits
        .whereType<Map<dynamic, dynamic>>()
        .map(_hitToStory)
        .whereType<Story>()
        .toList(growable: false);
  }

  /// Algolia returns a different envelope than the Firebase API; map the
  /// fields we care about so the UI doesn't need to special-case it.
  Story? _hitToStory(Map<dynamic, dynamic> hit) {
    final idStr = hit['objectID'];
    final id = idStr is String ? int.tryParse(idStr) : null;
    if (id == null) return null;
    final time = hit['created_at_i'];
    final commentCount = hit['num_comments'];
    return Story(
      id: id,
      type: 'story',
      by: hit['author'] as String?,
      time: time is num ? time.toInt() : null,
      title: hit['title'] as String?,
      url: hit['url'] as String?,
      score: (hit['points'] as num?)?.toInt(),
      descendants: commentCount is num ? commentCount.toInt() : null,
    );
  }
}

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return SearchRepository(ref.watch(apiClientProvider));
});
