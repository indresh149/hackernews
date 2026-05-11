import '../../stories/data/stories_repository.dart';
import '../../stories/domain/story.dart';
import '../domain/comment_node.dart';

/// Walks an HN comment tree and yields progressive snapshots so the UI can
/// render content as it arrives — rather than waiting for the entire tree
/// to load before showing any nesting.
///
/// Strategy:
///   1. Parallel-fetch every top-level comment. Emit them all (flat).
///   2. For each top-level comment in order, expand its full subtree
///      depth-first, then emit the tree with that subtree inserted in
///      place. The user sees the page fill in top-to-bottom with proper
///      nesting from the start.
///
/// Why depth-first per subtree (rather than BFS by global level): it keeps
/// the visible list in stable pre-order. Each emission only **appends** new
/// rows below the cursor, so the user's scroll position never shifts.
class CommentsLoader {
  CommentsLoader(this._repo);

  final StoriesRepository _repo;

  /// Cap depth so a pathological mega-thread can't blow up memory or time.
  static const int _maxDepth = 8;

  Stream<List<CommentNode>> streamTree(List<int> rootIds) async* {
    if (rootIds.isEmpty) return;

    final result = <CommentNode>[];

    // Phase 1: top-level. One parallel batch.
    final tops = await Future.wait(
      rootIds.map((id) => _repo.fetchItem(id).catchError((Object _) => null)),
    );
    for (var i = 0; i < tops.length; i++) {
      final s = tops[i];
      if (s == null || s.deleted || s.dead) continue;
      result.add(CommentNode(story: s, depth: 0, path: <int>[i]));
    }
    yield List<CommentNode>.unmodifiable(result);

    // Phase 2: depth-first per top-level, emit after each one. The visible
    // list grows downward — no rearranging.
    for (var topIdx = 0; topIdx < tops.length; topIdx++) {
      final top = tops[topIdx];
      if (top == null || top.deleted || top.dead || top.kids.isEmpty) {
        continue;
      }

      final subtree = <CommentNode>[];
      await _expand(
        top.kids,
        depth: 1,
        prefix: <int>[topIdx],
        out: subtree,
      );
      if (subtree.isEmpty) continue;

      // Re-find the top's position because earlier insertions may have
      // shifted indices.
      final pos = result.indexWhere(
        (n) => n.depth == 0 && n.path.length == 1 && n.path[0] == topIdx,
      );
      if (pos == -1) continue;
      result.insertAll(pos + 1, subtree);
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
