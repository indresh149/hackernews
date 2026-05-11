import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../bookmarks/presentation/bookmarks_provider.dart';
import '../domain/comment_node.dart';
import 'story_detail_notifier.dart';
import 'story_detail_state.dart';
import 'widgets/comment_tile.dart';
import 'widgets/story_header.dart';

/// Story detail screen.
///
/// Render strategy: a single [CustomScrollView] that hosts the header in a
/// [SliverToBoxAdapter] and the comments in a [SliverList]. Using slivers
/// keeps the entire screen scrollable as one unit, even on long threads,
/// without needing nested scroll views.
class StoryDetailPage extends ConsumerStatefulWidget {
  const StoryDetailPage({required this.id, super.key});
  final int id;

  @override
  ConsumerState<StoryDetailPage> createState() => _StoryDetailPageState();
}

class _StoryDetailPageState extends ConsumerState<StoryDetailPage> {
  final Set<String> _collapsedPaths = <String>{};

  String _pathKey(List<int> path) => path.join('.');

  void _toggle(CommentNode node) {
    final key = _pathKey(node.path);
    setState(() {
      if (!_collapsedPaths.add(key)) _collapsedPaths.remove(key);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(storyDetailProvider(widget.id));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Story'),
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(StoryDetailState state) {
    if (state.loadingStory) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = state.error;
    if (error != null && state.story == null) {
      return ErrorView(
        message: error,
        onRetry: () =>
            ref.read(storyDetailProvider(widget.id).notifier).retry(),
      );
    }
    final story = state.story;
    if (story == null) {
      return const EmptyView(
        icon: Icons.article_outlined,
        title: 'Story not found',
      );
    }

    final maxWidth = context.responsive<double>(
      phone: double.infinity,
      tablet: 720,
      desktop: 820,
    );

    final visibleNodes = _filterCollapsed(state);
    final hiddenCounts = _hiddenChildCounts(state);

    final isBookmarked = ref.watch(
      bookmarksProvider.select((s) => s.ids.contains(story.id)),
    );

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: StoryHeader(
                story: story,
                bookmarked: isBookmarked,
                onBookmarkTap: () => ref
                    .read(bookmarksProvider.notifier)
                    .toggle(story.id),
                onSharePressed: () => Share.share(
                  '${story.title ?? "Hacker News story"}\n${story.canonicalUrl}\n\nDiscussion: ${ApiEndpoints.hnItemWebUrl(story.id)}',
                ),
              ),
            ),
            if (state.loadingComments)
              const SliverToBoxAdapter(child: CommentSkeleton())
            else if (state.tree.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      story.kids.isEmpty
                          ? 'No comments yet.'
                          : '(no top-level comments visible)',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),
                  ),
                ),
              )
            else
              SliverList.separated(
                itemCount: visibleNodes.length,
                separatorBuilder: (_, _) => const Divider(height: 0),
                itemBuilder: (context, index) {
                  final node = visibleNodes[index];
                  final key = _pathKey(node.path);
                  return CommentTile(
                    story: node.story,
                    depth: node.depth,
                    collapsed: _collapsedPaths.contains(key),
                    hiddenChildCount: hiddenCounts[key] ?? 0,
                    onToggleCollapsed: () => _toggle(node),
                  );
                },
              ),
            if (state.loadingDeep)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  /// The comment tree is streamed in: first emission contains all top-level
  /// comments (flat), subsequent emissions insert each subtree. We always
  /// render whatever's in `tree` directly — no separate fallback path.
  List<CommentNode> _filterCollapsed(StoryDetailState state) {
    final source = state.tree;
    if (_collapsedPaths.isEmpty) return source;

    final collapsed = _collapsedPaths;
    final visible = <CommentNode>[];
    String? skipPrefix;
    for (final node in source) {
      final key = _pathKey(node.path);
      if (skipPrefix != null) {
        if (key.startsWith('$skipPrefix.')) continue;
        skipPrefix = null;
      }
      visible.add(node);
      if (collapsed.contains(key)) skipPrefix = key;
    }
    return visible;
  }

  /// For each collapsed parent, count how many descendants we are hiding so
  /// the collapsed-state row can show "+ N more replies hidden".
  Map<String, int> _hiddenChildCounts(StoryDetailState state) {
    final source =
        state.tree.isNotEmpty ? state.tree : const <CommentNode>[];
    final result = <String, int>{};
    for (final key in _collapsedPaths) {
      var count = 0;
      for (final node in source) {
        final nodeKey = _pathKey(node.path);
        if (nodeKey != key && nodeKey.startsWith('$key.')) count++;
      }
      result[key] = count;
    }
    return result;
  }
}
