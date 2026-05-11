import '../../stories/data/stories_repository.dart';
import '../../stories/domain/story.dart';
import '../domain/comment_node.dart';

/// Walks an HN comment tree and yields progressive snapshots so the UI can
/// render content as it arrives — rather than waiting for the entire tree
/// to load before showing any nesting.
///
/// Strategy: **one full subtree per emission, appended in rank order.**
///
///   1. Parallel-fetch every top-level comment up front (one round-trip).
///   2. For each top-level in HN's ranking order:
///        a. Depth-first expand its entire subtree (kids, grandkids, …)
///           up to `_maxDepth`.
///        b. Append the top-level + its subtree to the result.
///        c. Emit a snapshot.
///
/// Why no separate "flat top-level first" emission: that produced a jarring
/// rearrangement when subtrees inserted themselves under each parent. With
/// this strategy every comment that appears on screen is already in its
/// final, fully-threaded form. Each emission strictly **appends** to the
/// bottom — content above it never moves, so scroll position stays stable.
class CommentsLoader {
  CommentsLoader(this._repo);

  final StoriesRepository _repo;

  /// Cap depth so a pathological mega-thread can't blow up memory or time.
  static const int _maxDepth = 8;

  Stream<List<CommentNode>> streamTree(List<int> rootIds) async* {
    if (rootIds.isEmpty) return;

    // Pre-fetch all top-level comments in parallel up front — we need them
    // anyway and fetching them concurrently saves N-1 round-trips.
    final tops = await Future.wait(
      rootIds.map((id) => _repo.fetchItem(id).catchError((Object _) => null)),
    );

    final result = <CommentNode>[];

    for (var topIdx = 0; topIdx < tops.length; topIdx++) {
      final top = tops[topIdx];
      if (top == null || top.deleted || top.dead) continue;

      // Append the top-level row.
      result.add(CommentNode(story: top, depth: 0, path: <int>[topIdx]));

      // Then expand its full subtree depth-first and append it inline so
      // it shows fully threaded the moment it becomes visible.
      if (top.kids.isNotEmpty) {
        final subtree = <CommentNode>[];
        await _expand(
          top.kids,
          depth: 1,
          prefix: <int>[topIdx],
          out: subtree,
        );
        result.addAll(subtree);
      }

      yield List<CommentNode>.unmodifiable(result);
    }
  }

  Future<void> _expand(
    List<int> ids, {
    required int depth,
    required List<int> prefix,
    required List<CommentNode> out,
  }) async {
    if (ids.isEmpty || depth > _maxDepth) return;
    final stories = await Future.wait(
      ids.map((id) => _repo.fetchItem(id).catchError((Object _) => null)),
    );
    for (var i = 0; i < stories.length; i++) {
      final story = stories[i];
      if (story == null || story.deleted || story.dead) continue;
      final path = <int>[...prefix, i];
      out.add(CommentNode(story: story, depth: depth, path: path));
      if (story.kids.isNotEmpty && depth < _maxDepth) {
        await _expand(
          story.kids,
          depth: depth + 1,
          prefix: path,
          out: out,
        );
      }
    }
  }

  /// Fast path used by the detail page for the very first paint, before
  /// the streaming tree starts emitting. Equivalent to `streamTree`'s first
  /// emission but as a Future for simpler consumption.
  Future<List<Story>> loadFirstLevel(List<int> rootIds) async {
    if (rootIds.isEmpty) return const <Story>[];
    final stories = await Future.wait(
      rootIds.map((id) => _repo.fetchItem(id).catchError((Object _) => null)),
    );
    return <Story>[
      for (final s in stories)
        if (s != null && !s.deleted && !s.dead) s,
    ];
  }
}
