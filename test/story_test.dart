import 'package:flutter_test/flutter_test.dart';
import 'package:hackernews/features/stories/domain/story.dart';

void main() {
  group('Story.fromJson', () {
    test('parses a typical story payload', () {
      final story = Story.fromJson(<String, dynamic>{
        'id': 8863,
        'type': 'story',
        'by': 'dhouston',
        'time': 1175714200,
        'title': 'My YC app: Dropbox',
        'url': 'http://www.getdropbox.com/u/2/screencast.html',
        'score': 111,
        'descendants': 71,
        'kids': <int>[8952, 9224, 8917],
      });

      expect(story.id, 8863);
      expect(story.title, 'My YC app: Dropbox');
      expect(story.kids, <int>[8952, 9224, 8917]);
      expect(story.hasExternalUrl, isTrue);
    });

    test('handles missing optional fields gracefully', () {
      final story = Story.fromJson(<String, dynamic>{
        'id': 1,
        'type': 'comment',
      });
      expect(story.title, isNull);
      expect(story.kids, isEmpty);
      expect(story.hasExternalUrl, isFalse);
    });

    test('falls back to HN web URL when no external URL is present',
        () {
      final story = Story.fromJson(<String, dynamic>{
        'id': 1234,
        'type': 'story',
      });
      expect(
        story.canonicalUrl,
        'https://news.ycombinator.com/item?id=1234',
      );
    });
  });
}
