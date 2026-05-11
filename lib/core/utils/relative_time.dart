/// Formats a unix timestamp (seconds since epoch) the way the HN site does:
/// `5 minutes ago`, `2 hours ago`, `3 days ago`, ...
///
/// Designed to be pure and allocation-light so it can run in list builders
/// without showing up in profiles.
String formatRelativeTime(int unixSeconds, {DateTime? now}) {
  final ts = DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000);
  final reference = now ?? DateTime.now();
  final diff = reference.difference(ts);

  if (diff.isNegative) return 'just now';
  if (diff.inSeconds < 45) return 'just now';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return m == 1 ? '1 minute ago' : '$m minutes ago';
  }
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return h == 1 ? '1 hour ago' : '$h hours ago';
  }
  if (diff.inDays < 30) {
    final d = diff.inDays;
    return d == 1 ? '1 day ago' : '$d days ago';
  }
  if (diff.inDays < 365) {
    final months = diff.inDays ~/ 30;
    return months == 1 ? '1 month ago' : '$months months ago';
  }
  final years = diff.inDays ~/ 365;
  return years == 1 ? '1 year ago' : '$years years ago';
}
