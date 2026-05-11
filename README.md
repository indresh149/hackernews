# Hacker News Reader

A production-quality Hacker News reader built with Flutter. Browses the
official Firebase HN API with the look-and-feel of news.ycombinator.com,
plus the niceties you'd expect from a modern mobile app: dark mode,
bookmarks, search, pull-to-refresh, infinite scroll, and nested-comment
threading.

## Features

- **Six feeds** — Top, New, Best, Ask, Show, Jobs.
- **Story detail with nested comments** (bonus) — recursive tree pre-loaded
  in the background; collapse/expand any subtree by tapping its header.
- **Search** — Algolia-backed search across all of HN.
- **Bookmarks** — saved locally via `SharedPreferences`, syncs into the home
  feed and a dedicated bookmarks page.
- **Pull-to-refresh & infinite scroll** on every feed.
- **Light & dark themes** seeded from HN orange, with system / light / dark
  toggle in Settings.
- **Responsive** — single-column on phones, constrained reading width on
  tablets and desktop.
- **TTL caches** for both story IDs and individual items so back-navigation
  feels instant.

## Architecture

```
lib/
├── main.dart                          # Bootstrap: prefs, http client, ProviderScope
├── app/
│   ├── app.dart                       # MaterialApp.router
│   ├── router.dart                    # go_router declarative routes
│   ├── providers.dart                 # Shared apiClientProvider
│   └── theme/                         # Material 3 themes & HN palette
├── core/
│   ├── constants/                     # API endpoints
│   ├── network/                       # ApiClient + ApiException
│   ├── cache/                         # TTL in-memory cache w/ in-flight de-dup
│   ├── utils/                         # Date, URL, responsive helpers
│   └── widgets/                       # Shared error/empty/skeleton widgets
└── features/
    ├── stories/                       # Home feed (data → domain → presentation)
    ├── story_detail/                  # Story + nested comments
    ├── bookmarks/                     # Local persistence + bookmarks page
    ├── search/                        # Algolia search
    └── settings/                      # Theme switcher, settings page
```

The codebase follows feature-first **clean architecture**:

- **Data**: `ApiClient` → `HnApiDataSource` → `StoriesRepository` /
  `CommentsLoader`. Repositories own caching and parallelism.
- **Domain**: pure Dart `Story`, `StoryType`, `CommentNode`. No Flutter or
  network imports.
- **Presentation**: Riverpod `StateNotifier` per concern; widgets `select`
  only the fields they need so rebuilds stay narrow.

State management is **Riverpod** (`flutter_riverpod ^2.6`) — the
`StoriesNotifier` is keyed by `StoryType` via `family.autoDispose` so each
tab keeps its own pagination state, and is held alive for two minutes after
the user navigates away to avoid repeated round-trips.

Routing is **go_router** with a single declarative route table in
`lib/app/router.dart`. Deep links work out of the box: `/story/:id`,
`/bookmarks`, `/settings`.

## Performance notes

- Comments load in **two phases**: first level renders immediately, then
  the deep tree streams in. Big threads (1000+ comments) stay interactive
  throughout.
- The deep tree is **pre-flattened** into a depth-tagged list so it can
  render in a virtualised `SliverList` instead of a `Column`-of-
  `Expandable`s.
- HN comments use a tiny HTML subset (`<p>`, `<a>`, `<i>`, `<pre>`,
  `<code>`). The `HnHtmlText` widget renders that subset directly via
  `RichText` rather than pulling in a full HTML engine.
- A single `http.Client` is shared by the whole app to keep one connection
  pool, and an in-memory TTL cache de-duplicates concurrent fetches for the
  same item id.

## Running

```bash
flutter pub get
flutter run                  # device or emulator
flutter test                 # unit + widget tests
flutter analyze              # lints
flutter build apk            # release Android build
```

Targets: Android, iOS, Web, macOS, Linux, Windows. The app uses only
cross-platform packages — no platform channels — so all targets build
without extra setup.

## Tests

- `test/story_test.dart` — JSON parsing, fallback URL behaviour
- `test/relative_time_test.dart` — date formatter edge cases
- `test/widget_test.dart` — CategoryTabBar interaction smoke test

## API references

- HN Firebase API: <https://github.com/HackerNews/API>
- HN web: <https://news.ycombinator.com/>
- Algolia search index: <https://hn.algolia.com/api>
