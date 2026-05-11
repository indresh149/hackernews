import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/story.dart';
import '../domain/story_type.dart';

/// Thin adapter between the HTTP client and the repository.
///
/// Responsibilities:
///   * pick the correct list endpoint per [StoryType]
///   * parse single-item payloads into [Story]
///   * surface `ApiException.parse` if the response shape is wrong
///
/// Caching, in-flight de-dup, and pagination logic live one layer up so this
/// file stays a pure transport mapper.
class HnApiDataSource {
  HnApiDataSource(this._client);
  final ApiClient _client;

  Future<List<int>> fetchStoryIds(StoryType type) async {
    debugPrint('[DataSource] fetchStoryIds(${type.label}): awaiting getJson');
    final body = await _client.getJson(type.endpoint);
    debugPrint(
      '[DataSource] fetchStoryIds(${type.label}): getJson returned '
      '${body.runtimeType}',
    );
    if (body is! List) {
      throw ApiException.parse(
        'Expected a JSON list at ${type.endpoint}, got ${body.runtimeType}.',
      );
    }
    final result =
        body.whereType<num>().map((dynamic n) => (n as num).toInt()).toList(
              growable: false,
            );
    debugPrint(
      '[DataSource] fetchStoryIds(${type.label}): parsed ${result.length} ints',
    );
    return result;
  }

  /// Returns `null` when HN says the item no longer exists (e.g. deleted),
  /// keeping the caller free of "key vs. value" sentinel checks.
  Future<Story?> fetchItem(int id) async {
    final body = await _client.getJson('https://hacker-news.firebaseio.com/v0/item/$id.json');
    if (body == null) return null;
    if (body is! Map) {
      throw ApiException.parse(
        'Expected a JSON object for item $id, got ${body.runtimeType}.',
      );
    }
    return Story.fromJson(Map<String, dynamic>.from(body));
  }
}

/// Wired in `app/providers.dart`.
final hnApiDataSourceProvider = Provider<HnApiDataSource>((ref) {
  throw UnimplementedError(
    'hnApiDataSourceProvider must be overridden in main.dart',
  );
});
