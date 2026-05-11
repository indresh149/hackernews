import '../../../core/constants/api_endpoints.dart';

/// The five HN feed types exposed in the home page tab bar plus `job`,
/// matching the categories visible on news.ycombinator.com.
enum StoryType {
  top('Top', ApiEndpoints.topStories),
  newest('New', ApiEndpoints.newStories),
  best('Best', ApiEndpoints.bestStories),
  ask('Ask', ApiEndpoints.askStories),
  show('Show', ApiEndpoints.showStories),
  jobs('Jobs', ApiEndpoints.jobStories);

  const StoryType(this.label, this.endpoint);

  final String label;
  final String endpoint;
}
