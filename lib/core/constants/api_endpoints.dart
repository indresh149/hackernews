/// Hacker News Firebase API endpoints.
///
/// Reference: https://github.com/HackerNews/API
class ApiEndpoints {
  ApiEndpoints._();

  static const String base = 'https://hacker-news.firebaseio.com/v0';

  static const String topStories = '$base/topstories.json';
  static const String newStories = '$base/newstories.json';
  static const String bestStories = '$base/beststories.json';
  static const String askStories = '$base/askstories.json';
  static const String showStories = '$base/showstories.json';
  static const String jobStories = '$base/jobstories.json';

  static String item(int id) => '$base/item/$id.json';
  static String user(String id) => '$base/user/$id.json';

  /// Algolia HN search (used for the search feature).
  static const String search =
      'https://hn.algolia.com/api/v1/search?tags=story&query=';

  /// Public HN web URL — used as the canonical URL for Ask/Show/job posts
  /// that don't have a `url` field.
  static String hnItemWebUrl(int id) =>
      'https://news.ycombinator.com/item?id=$id';
}
