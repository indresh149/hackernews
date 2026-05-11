import '../../stories/domain/story.dart';

/// A flattened comment node ready to be rendered by the comment list.
///
/// We pre-flatten the recursive HN tree into a depth-tagged list so the
/// detail page can use a single [ListView.builder] (with all of its
/// virtualisation benefits) rather than a `Column` of nested expandable
/// widgets, which is the common but performance-killing pattern in HN
/// readers.
class CommentNode {
  const CommentNode({
    required this.story,
    required this.depth,
    required this.path,
  });

  /// The underlying HN item. Comments share the [Story] type because the
  /// API uses a single envelope; only `text` and `kids` matter here.
  final Story story;

  /// 0 for top-level comments, increasing for replies.
  final int depth;

  /// Index trail from the root. Used as a stable key when collapsing/
  /// expanding subtrees.
  final List<int> path;
}
