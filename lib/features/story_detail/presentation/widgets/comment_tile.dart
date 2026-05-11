import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/launch_url.dart';
import '../../../../core/utils/relative_time.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../stories/domain/story.dart';
import 'hn_html_text.dart';

/// Renders a single comment in the flattened comment list.
///
/// Visual hierarchy is conveyed by:
///   * a left-edge color bar whose hue cycles by depth, so deeply-nested
///     replies are scannable without re-reading every header
///   * a left padding that grows with depth (capped so 8-deep threads stay
///     readable on a phone)
///
/// Tapping the row toggles a "collapsed" state which the parent uses to
/// hide descendants in the flat list.
class CommentTile extends StatelessWidget {
  const CommentTile({
    required this.story,
    required this.depth,
    required this.collapsed,
    required this.hiddenChildCount,
    required this.onToggleCollapsed,
    super.key,
  });

  final Story story;
  final int depth;
  final bool collapsed;
  final int hiddenChildCount;
  final VoidCallback onToggleCollapsed;

  static const double _stepIndent = 14;
  static const double _maxIndent = 56;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final indent = (_stepIndent * depth).clamp(0, _maxIndent).toDouble();
    final stripeColor = AppColors.depthColor(depth);
    final time = story.time;

    return InkWell(
      onTap: onToggleCollapsed,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12 + indent, 10, 12, 8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: stripeColor, width: 2.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    collapsed
                        ? Icons.add_circle_outline_rounded
                        : Icons.remove_circle_outline_rounded,
                    size: 14,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    story.by ?? 'unknown',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (time != null)
                    Text(
                      formatRelativeTime(time),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                ],
              ),
              if (collapsed)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    hiddenChildCount > 0
                        ? '+ $hiddenChildCount more replies hidden'
                        : '(collapsed)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                )
              else if (story.text != null && story.text!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: HnHtmlText(
                    html: story.text!,
                    onLinkTap: (url) => launchExternalUrl(
                      url,
                      messenger: ScaffoldMessenger.of(context),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class CommentSkeleton extends StatelessWidget {
  const CommentSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerWrapper(
      child: ListView.separated(
        shrinkWrap: true,
        primary: false,
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: 6,
        separatorBuilder: (_, _) => const Divider(height: 0),
        itemBuilder: (context, index) {
          return Padding(
            padding: EdgeInsets.fromLTRB(12 + (index % 3) * 16.0, 12, 12, 12),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SkeletonBox(height: 12, width: 120),
                SizedBox(height: 8),
                SkeletonBox(height: 12),
                SizedBox(height: 6),
                SkeletonBox(height: 12, width: 220),
              ],
            ),
          );
        },
      ),
    );
  }
}
