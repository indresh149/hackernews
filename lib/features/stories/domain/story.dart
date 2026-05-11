import '../../../core/constants/api_endpoints.dart';

/// Immutable representation of a Hacker News item.
///
/// HN's `/item/<id>.json` returns the same envelope for every item kind
/// (story, comment, job, poll), differing only in which fields are present.
/// We model that as a single class with optional fields rather than a
/// sealed hierarchy: it keeps the JSON parsing and list rendering simple.
class Story {
  const Story({
    required this.id,
    required this.type,
    this.by,
    this.time,
    this.title,
    this.text,
    this.url,
    this.score,
    this.descendants,
    this.kids = const <int>[],
    this.deleted = false,
    this.dead = false,
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    final rawKids = json['kids'];
    final kids = rawKids is List
        ? rawKids.whereType<num>().map((dynamic n) => (n as num).toInt()).toList(growable: false)
        : const <int>[];
    return Story(
      id: (json['id'] as num).toInt(),
      type: (json['type'] as String?) ?? 'story',
      by: json['by'] as String?,
      time: (json['time'] as num?)?.toInt(),
      title: json['title'] as String?,
      text: json['text'] as String?,
      url: json['url'] as String?,
      score: (json['score'] as num?)?.toInt(),
      descendants: (json['descendants'] as num?)?.toInt(),
      kids: kids,
      deleted: (json['deleted'] as bool?) ?? false,
      dead: (json['dead'] as bool?) ?? false,
    );
  }

  final int id;
  final String type;
  final String? by;
  final int? time;
  final String? title;
  final String? text;
  final String? url;
  final int? score;
  final int? descendants;
  final List<int> kids;
  final bool deleted;
  final bool dead;

  bool get hasExternalUrl => url != null && url!.isNotEmpty;

  /// Always-resolvable URL: prefer the story's external link, otherwise the
  /// canonical HN web page (which is what we want for Ask/Show/jobs and
  /// for sharing).
  String get canonicalUrl =>
      hasExternalUrl ? url! : ApiEndpoints.hnItemWebUrl(id);

  bool get isJob => type == 'job';
  bool get isStory => type == 'story';
  bool get isComment => type == 'comment';
}
