import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/launch_url.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../bookmarks/presentation/bookmarks_provider.dart';
import '../../search/presentation/search_page.dart';
import '../domain/story.dart';
import '../domain/story_type.dart';
import 'stories_notifier.dart';
import 'stories_state.dart';
import 'widgets/category_tab_bar.dart';
import 'widgets/story_skeleton.dart';
import 'widgets/story_tile.dart';

/// Home shell. Hosts the category bar plus a single feed list bound to the
/// active [StoryType]. Switching tabs swaps the underlying provider via
/// `ref.watch(storiesProvider(type))`, so each feed retains its own scroll
/// position and pagination state.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  StoryType _selected = StoryType.top;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 600) {
      ref.read(storiesProvider(_selected).notifier).loadMore();
    }
  }

  void _setType(StoryType type) {
    if (_selected == type) {
      // Tapping the active tab: scroll to top.
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    setState(() => _selected = type);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(storiesProvider(_selected));

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.only(left: 12),
          child: _YBadge(),
        ),
        leadingWidth: 44,
        title: const Text('Hacker News'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SearchPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.bookmark_rounded),
            tooltip: 'Bookmarks',
            onPressed: () => context.go('/bookmarks'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Settings',
            onPressed: () => context.go('/settings'),
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(64.h),
          child: Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: CategoryTabBar(
              selected: _selected,
              onSelected: _setType,
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: _buildBody(context, state),
      ),
    );
  }

  Widget _buildBody(BuildContext context, StoriesState state) {
    // Error path always wins so a stuck/failed load can never sit invisible.
    if (state.error != null && state.items.isEmpty) {
      return ErrorView(
        message: state.error!,
        onRetry: () => ref.read(storiesProvider(_selected).notifier).retry(),
      );
    }
    if (state.initialLoading && state.items.isEmpty) {
      return _LoadingView(label: 'Loading ${_selected.label} stories…');
    }
    if (state.isEmpty) {
      return const EmptyView(
        title: 'No stories here yet',
        subtitle: 'Pull down to refresh.',
      );
    }
    return RefreshIndicator(
      onRefresh: () =>
          ref.read(storiesProvider(_selected).notifier).refresh(),
      child: _StoriesList(
        controller: _scrollController,
        items: state.items,
        loadingMore: state.loadingMore,
        hasMore: state.hasMore,
      ),
    );
  }
}

/// Wraps the skeleton with a live status line so the user always has feedback
/// that something is in flight — and after 8 seconds, a hint that the
/// network might be slow / something is off. Without this, a hanging request
/// looks identical to a fast one for the entire 10-second timeout window.
class _LoadingView extends StatefulWidget {
  const _LoadingView({required this.label});
  final String label;

  @override
  State<_LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<_LoadingView> {
  bool _slow = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 8), () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _slow
                      ? '${widget.label} — this is taking longer than usual. '
                          'Check your connection.'
                      : widget.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Expanded(child: StorySkeletonList()),
      ],
    );
  }
}

class _StoriesList extends ConsumerWidget {
  const _StoriesList({
    required this.controller,
    required this.items,
    required this.loadingMore,
    required this.hasMore,
  });

  final ScrollController controller;
  final List<Story> items;
  final bool loadingMore;
  final bool hasMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // On wider screens the dense single-column list wastes horizontal real
    // estate. Constrain the list to ~720dp so reading line-length stays
    // comfortable on tablets and desktop.
    final maxWidth = context.responsive<double>(
      phone: double.infinity,
      tablet: 720,
      desktop: 820,
    );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: ListView.separated(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32, top: 4),
          itemCount: items.length + (hasMore ? 1 : 0),
          separatorBuilder: (_, _) =>
              const Divider(height: 0, indent: 12, endIndent: 12),
          itemBuilder: (context, index) {
            if (index >= items.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            }
            final story = items[index];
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
                  onCommentsTap: () =>
                      context.go('/story/${story.id}?tab=comments'),
                  onBookmarkTap: () => ref
                      .read(bookmarksProvider.notifier)
                      .toggle(story.id),
                  onLongPress: () => _showActions(context, story),
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _showActions(BuildContext context, Story story) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.open_in_browser_rounded),
                title: const Text('Open link'),
                subtitle: Text(story.canonicalUrl),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  launchExternalUrl(
                    story.canonicalUrl,
                    messenger: ScaffoldMessenger.of(context),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.forum_outlined),
                title: const Text('Open HN discussion'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.go('/story/${story.id}');
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The orange "Y" badge mimicking HN's logo. Pure paint; no asset to ship.
class _YBadge extends StatelessWidget {
  const _YBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: const Text(
        'Y',
        style: TextStyle(
          color: Color(0xFFFF6600),
          fontWeight: FontWeight.w900,
          fontSize: 18,
          height: 1,
        ),
      ),
    );
  }
}
