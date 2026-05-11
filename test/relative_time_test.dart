import 'package:flutter_test/flutter_test.dart';
import 'package:hackernews/core/utils/relative_time.dart';

void main() {
  group('formatRelativeTime', () {
    final now = DateTime.utc(2026, 5, 9, 12, 0, 0);
    int secondsBefore(Duration d) =>
        now.subtract(d).millisecondsSinceEpoch ~/ 1000;

    test('< 45 seconds renders as "just now"', () {
      expect(
        formatRelativeTime(secondsBefore(const Duration(seconds: 30)),
            now: now),
        'just now',
      );
    });

    test('singularises 1 minute / hour / day', () {
      expect(
        formatRelativeTime(secondsBefore(const Duration(minutes: 1)),
            now: now),
        '1 minute ago',
      );
      expect(
        formatRelativeTime(secondsBefore(const Duration(hours: 1)), now: now),
        '1 hour ago',
      );
      expect(
        formatRelativeTime(secondsBefore(const Duration(days: 1)), now: now),
        '1 day ago',
      );
    });

    test('plural form past 1 unit', () {
      expect(
        formatRelativeTime(secondsBefore(const Duration(minutes: 30)),
            now: now),
        '30 minutes ago',
      );
      expect(
        formatRelativeTime(secondsBefore(const Duration(hours: 5)), now: now),
        '5 hours ago',
      );
    });

    test('rolls over to days, months, years', () {
      expect(
        formatRelativeTime(secondsBefore(const Duration(days: 60)), now: now),
        '2 months ago',
      );
      expect(
        formatRelativeTime(secondsBefore(const Duration(days: 800)),
            now: now),
        '2 years ago',
      );
    });
  });
}
