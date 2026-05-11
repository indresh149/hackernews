import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/bookmarks/presentation/bookmarks_page.dart';
import '../features/settings/settings_page.dart';
import '../features/stories/presentation/home_page.dart';
import '../features/story_detail/presentation/story_detail_page.dart';

/// Declarative route table. Keeping all routes in one place makes deep-link
/// behaviour and back-stack rules easier to reason about than scattering
/// `Navigator.push` calls across pages.
final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      builder: (context, state) => const HomePage(),
      routes: <RouteBase>[
        GoRoute(
          path: 'story/:id',
          builder: (context, state) {
            final raw = state.pathParameters['id'];
            final id = int.tryParse(raw ?? '');
            if (id == null) return const _NotFoundPage();
            return StoryDetailPage(id: id);
          },
        ),
        GoRoute(
          path: 'bookmarks',
          builder: (context, state) => const BookmarksPage(),
        ),
        GoRoute(
          path: 'settings',
          builder: (context, state) => const SettingsPage(),
        ),
      ],
    ),
  ],
  errorBuilder: (context, state) => const _NotFoundPage(),
);

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Not found')),
      body: const Center(child: Text('That page does not exist.')),
    );
  }
}
