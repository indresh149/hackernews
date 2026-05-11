import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../bookmarks/presentation/bookmarks_provider.dart';
import '../../stories/domain/story.dart';
import '../../stories/presentation/widgets/story_tile.dart';
import '../data/search_repository.dart';

/// Algolia-backed search. Debounces input by 350ms so typing doesn't
/// hammer the network for every keystroke.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  Future<List<Story>>? _future;
  String _activeQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      setState(() {
        _future = null;
        _activeQuery = '';
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      setState(() {
        _activeQuery = query;
        _future = ref.read(searchRepositoryProvider).search(query);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onChanged,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          cursorColor: Colors.white,
          decoration: const InputDecoration(
            hintText: 'Search Hacker News...',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
          ),
        ),
        actions: <Widget>[
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _controller.clear();
                _onChanged('');
              },
            ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_future == null) {
      return const EmptyView(
        icon: Icons.search_rounded,
        title: 'Search powered by Algolia',
        subtitle: 'Find stories by title, author, or keywords.',
      );
    }
    return FutureBuilder<List<Story>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          final err = snapshot.error;
          final message = err is ApiException ? err.message : err.toString();
          return ErrorView(
            message: message,
            onRetry: () => setState(() {
              _future =
                  ref.read(searchRepositoryProvider).search(_activeQuery);
            }),
          );
        }
        final results = snapshot.data ?? const <Story>[];
        if (results.isEmpty) {
          return EmptyView(
            icon: Icons.search_off_rounded,
            title: 'No matches for "$_activeQuery"',
            subtitle: 'Try a different keyword.',
          );
        }
        return ListView.separated(
          itemCount: results.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 0, indent: 12, endIndent: 12),
          itemBuilder: (context, index) {
            final story = results[index];
            return Consumer(
              builder: (context, ref, _) {
                final isBookmarked = ref.watch(
                  bookmarksProvider.select(
                    (s) => s.ids.contains(story.id),
                  ),
                );
                return StoryTile(
                  story: story,
                  index: index,
                  bookmarked: isBookmarked,
                  onTap: () => context.go('/story/${story.id}'),
                  onCommentsTap: () => context.go('/story/${story.id}'),
                  onBookmarkTap: () => ref
                      .read(bookmarksProvider.notifier)
                      .toggle(story.id),
                );
              },
            );
          },
        );
      },
    );
  }
}
