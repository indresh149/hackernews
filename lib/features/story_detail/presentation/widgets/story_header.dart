import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/launch_url.dart';
import '../../../../core/utils/relative_time.dart';
import '../../../../core/utils/url_helper.dart';
import '../../../stories/domain/story.dart';
import 'hn_html_text.dart';

/// Sticky-style header at the top of the detail page. Shows the title,
/// metadata pills, the story body if it has one (Ask HN posts have body
/// text), and a primary CTA to open the external link.
class StoryHeader extends StatelessWidget {
  const StoryHeader({
    required this.story,
    required this.bookmarked,
    required this.onBookmarkTap,
    required this.onSharePressed,
    super.key,
  });

  final Story story;
  final bool bookmarked;
  final VoidCallback onBookmarkTap;
  final VoidCallback onSharePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final host = UrlHelper.prettyHost(story.url);
    final favicon = UrlHelper.faviconUrl(story.url, size: 64);
    final time = story.time;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (favicon != null) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 5, right: 10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: CachedNetworkImage(
                      imageUrl: favicon,
                      width: 22,
                      height: 22,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => const SizedBox(
                        width: 22,
                        height: 22,
                      ),
                      errorWidget: (_, _, _) =>
                          const Icon(Icons.public, size: 22),
                    ),
                  ),
                ),
              ],
              Expanded(
                child: Text(
                  story.title ?? '(untitled)',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          if (host != null) ...<Widget>[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 32),
              child: Text(
                host,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.outline,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: <Widget>[
              if (story.score != null)
                _Badge(
                  icon: Icons.arrow_upward_rounded,
                  label: '${story.score} points',
                ),
              if (story.by != null)
                _Badge(
                  icon: Icons.person_outline_rounded,
                  label: story.by!,
                ),
              if (time != null)
                _Badge(
                  icon: Icons.schedule_rounded,
                  label: formatRelativeTime(time),
                ),
              _Badge(
                icon: Icons.mode_comment_outlined,
                label: '${story.descendants ?? 0} comments',
              ),
            ],
          ),
          if (story.text != null && story.text!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            HnHtmlText(
              html: story.text!,
              onLinkTap: (url) => launchExternalUrl(
                url,
                messenger: ScaffoldMessenger.of(context),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              if (story.hasExternalUrl)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => launchExternalUrl(
                      story.url,
                      messenger: ScaffoldMessenger.of(context),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Open link'),
                  ),
                ),
              if (story.hasExternalUrl) const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: onBookmarkTap,
                icon: Icon(
                  bookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                ),
                tooltip:
                    bookmarked ? 'Remove bookmark' : 'Bookmark this story',
              ),
              const SizedBox(width: 4),
              IconButton.filledTonal(
                onPressed: onSharePressed,
                icon: const Icon(Icons.share_rounded),
                tooltip: 'Share',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: theme.colorScheme.outline),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
