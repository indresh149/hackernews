import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../stories/data/stories_repository.dart';
import '../data/comments_loader.dart';
import '../domain/comment_node.dart';
import 'story_detail_state.dart';

/// Loads a story header, then streams its comment tree progressively so the
/// reader can start scrolling well before the deepest reply is fetched.
class StoryDetailNotifier extends StateNotifier<StoryDetailState> {
  StoryDetailNotifier(this._repo, this._loader, this._id)
      : super(const StoryDetailState()) {
    _bootstrap();
  }

  final StoriesRepository _repo;
  final CommentsLoader _loader;
  final int _id;
  StreamSubscription<List<CommentNode>>? _treeSub;

  Future<void> _bootstrap() async {
    try {
      final story = await _repo.fetchItem(_id);
      if (!mounted) return;
      if (story == null) {
        state = state.copyWith(
          loadingStory: false,
          error: 'This story was deleted or does not exist.',
        );
        return;
      }
      state = state.copyWith(
        story: story,
        loadingStory: false,
        loadingComments: story.kids.isNotEmpty,
        loadingDeep: false,
      );

      if (story.kids.isEmpty) return;

      // Subscribe to the streaming tree. Each emission progressively fills
      // in more of the visible thread; `loadingDeep` stays true until the
      // stream completes, driving the bottom spinner.
      _treeSub = _loader.streamTree(story.kids).listen(
        (tree) {
          if (!mounted) return;
          state = state.copyWith(
            tree: tree,
            loadingComments: false,
            loadingDeep: true,
          );
        },
        onError: (Object e, StackTrace st) {
          if (!mounted) return;
          state = state.copyWith(
            loadingComments: false,
            loadingDeep: false,
            error: e is ApiException ? e.message : e.toString(),
          );
        },
        onDone: () {
          if (!mounted) return;
          state = state.copyWith(loadingDeep: false);
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        loadingStory: false,
        loadingComments: false,
        loadingDeep: false,
        error: e.message,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        loadingStory: false,
        loadingComments: false,
        loadingDeep: false,
        error: e.toString(),
      );
    }
  }

  @override
  void dispose() {
    _treeSub?.cancel();
    super.dispose();
  }

  Future<void> retry() async {
    await _treeSub?.cancel();
    _treeSub = null;
    state = const StoryDetailState();
    await _bootstrap();
  }
}

final commentsLoaderProvider = Provider<CommentsLoader>((ref) {
  return CommentsLoader(ref.watch(storiesRepositoryProvider));
});

final storyDetailProvider = StateNotifierProvider.family
    .autoDispose<StoryDetailNotifier, StoryDetailState, int>((ref, id) {
  return StoryDetailNotifier(
    ref.watch(storiesRepositoryProvider),
    ref.watch(commentsLoaderProvider),
    id,
  );
});
