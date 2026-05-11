import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/relative_time.dart';
import '../../../../core/utils/url_helper.dart';
import '../../domain/story.dart';

/// Single row in the home feed. Tapping the row navigates to the detail
/// screen; tapping the comments pill opens the same screen scrolled to the
/// comments section. Long-press exposes share / open-in-browser actions
/// from the parent.
class StoryTile extends StatelessWidget {
  const StoryTile({
    required this.story,
    required this.index,
    required this.onTap,
    required this.onCommentsTap,
    this.onLongPress,
    this.bookmarked = false,
    this.onBookmarkTap,
    super.key,
  });

  final Story story;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onCommentsTap;
  final VoidCallback? onLongPress;
  final bool bookmarked;
  final VoidCallback? onBookmarkTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final host = UrlHelper.prettyHost(story.url);
    final favicon = UrlHelper.faviconUrl(story.url, size: 64);
    final time = story.time;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 32,
              child: Text(
                '${index + 1}.',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: scheme.outline,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
                textAlign: TextAlign.right,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (favicon != null) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: 3, right: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: CachedNetworkImage(
                              imageUrl: favicon,
                              width: 16,
                              height: 16,
                              fit: BoxFit.cover,
                              placeholder: (_, _) => const SizedBox(
                                width: 16,
                                height: 16,
                              ),
                              errorWidget: (_, _, _) =>
                                  const Icon(Icons.public, size: 16),
                            ),
                          ),
                        ),
                      ],
                      Expanded(
                        child: Text(
                          story.title ?? '(untitled)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (host != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 24, top: 2),
                      child: Text(
                        host,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.outline,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 0),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (story.score != null)
                          _Meta(
                            icon: Icons.arrow_upward_rounded,
                            label: '${story.score}',
                          ),
                        if (story.by != null)
                          _Meta(
                            icon: Icons.person_outline_rounded,
                            label: story.by!,
                          ),
                        if (time != null)
                          _Meta(
                            icon: Icons.schedule_rounded,
                            label: formatRelativeTime(time),
                          ),
                        InkWell(
                          onTap: onCommentsTap,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            child: _Meta(
                              icon: Icons.mode_comment_outlined,
                              label: '${story.descendants ?? 0}',
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (onBookmarkTap != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  bookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: bookmarked ? scheme.primary : scheme.outline,
                ),
                onPressed: onBookmarkTap,
                tooltip:
                    bookmarked ? 'Remove bookmark' : 'Bookmark this story',
              ),
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label, this.color});
  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.outline;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: c),
        ),
      ],
    );
  }
}
