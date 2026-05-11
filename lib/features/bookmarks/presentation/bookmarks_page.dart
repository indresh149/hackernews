import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_view.dart';
import '../../stories/data/stories_repository.dart';
import '../../stories/domain/story.dart';
import '../../stories/presentation/widgets/story_tile.dart';
import 'bookmarks_provider.dart';

/// Lists every bookmarked story. Each row hydrates lazily through the
/// repository so we benefit from the same TTL cache used by the home feed.
class BookmarksPage extends ConsumerWidget {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(bookmarksProvider.select((s) => s.order));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bookmarks'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/'),
        ),
        actions: <Widget>[
          if (ids.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: 'Clear all',
              onPressed: () => _confirmClear(context, ref),
            ),
        ],
      ),
      body: ids.isEmpty
          ? const EmptyView(
              icon: Icons.bookmark_border_rounded,
              title: 'No bookmarks yet',
              subtitle:
                  'Tap the bookmark icon on any story to save it for later.',
            )
          : ListView.separated(
              itemCount: ids.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 0, indent: 12, endIndent: 12),
              itemBuilder: (context, index) {
                final id = ids[index];
                return _BookmarkRow(id: id, index: index);
              },
            ),
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all bookmarks?'),
        content: const Text('This cannot be undone.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await ref.read(bookmarksProvider.notifier).clear();
    }
  }
}

class _BookmarkRow extends ConsumerWidget {
  const _BookmarkRow({required this.id, required this.index});
  final int id;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(storiesRepositoryProvider);
    return FutureBuilder<Story?>(
      future: repo.fetchItem(id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Center(
              child: SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        final story = snapshot.data;
        if (story == null) {
          return ListTile(
            title: Text('Story #$id is unavailable'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () =>
                  ref.read(bookmarksProvider.notifier).remove(id),
            ),
          );
        }
        return StoryTile(
          story: story,
          index: index,
          bookmarked: true,
          onTap: () => context.go('/story/${story.id}'),
          onCommentsTap: () => context.go('/story/${story.id}'),
          onBookmarkTap: () =>
              ref.read(bookmarksProvider.notifier).toggle(story.id),
        );
      },
    );
  }
}
