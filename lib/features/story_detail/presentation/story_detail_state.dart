import '../../stories/domain/story.dart';
import '../domain/comment_node.dart';

/// State for one open detail page.
///
/// We track three loading flags rather than a single one because the UI
/// needs different feedback for each phase:
///   * `loadingStory`     — full-page spinner; nothing to show yet
///   * `loadingComments`  — header rendered, comments pulse (skeleton)
///   * `loadingDeep`      — comments visible, nested replies streaming in
///
/// The tree is fed by `CommentsLoader.streamTree`: the first emission
/// contains all top-level comments (flat), each subsequent emission inserts
/// one top-level's full subtree. `loadingDeep` stays true until the stream
/// closes.
class StoryDetailState {
  const StoryDetailState({
    this.story,
    this.tree = const <CommentNode>[],
    this.loadingStory = true,
    this.loadingComments = false,
    this.loadingDeep = false,
    this.error,
  });

  final Story? story;
  final List<CommentNode> tree;
  final bool loadingStory;
  final bool loadingComments;
  final bool loadingDeep;
  final String? error;

  StoryDetailState copyWith({
    Story? story,
    List<CommentNode>? tree,
    bool? loadingStory,
    bool? loadingComments,
    bool? loadingDeep,
    Object? error = _sentinel,
  }) {
    return StoryDetailState(
      story: story ?? this.story,
      tree: tree ?? this.tree,
      loadingStory: loadingStory ?? this.loadingStory,
      loadingComments: loadingComments ?? this.loadingComments,
      loadingDeep: loadingDeep ?? this.loadingDeep,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

const Object _sentinel = Object();
