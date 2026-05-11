import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:html_unescape/html_unescape_small.dart';

/// Lightweight renderer for the small subset of HTML that HN comments use:
///
///   * `<p>` paragraph breaks
///   * `<a href="...">` links
///   * `<i>` italics
///   * `<pre><code>` code blocks
///
/// Pulling in a full HTML engine for that subset would be overkill (and
/// flutter_html has its own runtime cost on long threads). This handles
/// what HN actually emits while staying allocation-frugal.
class HnHtmlText extends StatelessWidget {
  const HnHtmlText({
    required this.html,
    required this.onLinkTap,
    this.style,
    super.key,
  });

  final String html;
  final TextStyle? style;
  final ValueChanged<String> onLinkTap;

  static final HtmlUnescape _unescape = HtmlUnescape();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base =
        style ?? theme.textTheme.bodyMedium?.copyWith(height: 1.45) ??
            const TextStyle(height: 1.45);

    final paragraphs = _splitParagraphs(html);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (var i = 0; i < paragraphs.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 10),
          _buildParagraph(context, paragraphs[i], base, theme),
        ],
      ],
    );
  }

  Widget _buildParagraph(
    BuildContext context,
    String raw,
    TextStyle base,
    ThemeData theme,
  ) {
    if (raw.startsWith('<pre>')) {
      final code = _unescape
          .convert(raw.replaceAll(RegExp('<pre><code>|</code></pre>|<pre>|</pre>'), ''));
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(6),
        ),
        child: SelectableText(
          code,
          style: base.copyWith(
            fontFamily: 'monospace',
            fontSize: (base.fontSize ?? 14) - 1,
          ),
        ),
      );
    }

    return SelectableText.rich(
      TextSpan(
        style: base,
        children: _toSpans(raw, base, theme),
      ),
    );
  }

  List<String> _splitParagraphs(String input) {
    // HN delimits paragraphs by `<p>` (with no closing tag). The first
    // paragraph has no opening tag — the body text is just the prefix.
    final parts = input.split(RegExp('<p>'));
    return <String>[
      for (final p in parts)
        if (p.trim().isNotEmpty) p.trim(),
    ];
  }

  List<InlineSpan> _toSpans(
    String input,
    TextStyle base,
    ThemeData theme,
  ) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(
      '<a[^>]*href="([^"]*)"[^>]*>(.*?)</a>|<i>(.*?)</i>|<code>(.*?)</code>',
      dotAll: true,
    );
    var index = 0;
    for (final match in pattern.allMatches(input)) {
      if (match.start > index) {
        spans.add(TextSpan(
          text: _unescape.convert(input.substring(index, match.start)),
        ));
      }
      if (match.group(1) != null) {
        final href = match.group(1)!;
        final label = _unescape.convert(match.group(2) ?? href);
        spans.add(
          TextSpan(
            text: label,
            style: base.copyWith(
              color: theme.colorScheme.primary,
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()..onTap = () => onLinkTap(href),
          ),
        );
      } else if (match.group(3) != null) {
        spans.add(TextSpan(
          text: _unescape.convert(match.group(3)!),
          style: base.copyWith(fontStyle: FontStyle.italic),
        ));
      } else if (match.group(4) != null) {
        spans.add(TextSpan(
          text: _unescape.convert(match.group(4)!),
          style: base.copyWith(
            fontFamily: 'monospace',
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
        ));
      }
      index = match.end;
    }
    if (index < input.length) {
      spans.add(TextSpan(text: _unescape.convert(input.substring(index))));
    }
    return spans;
  }
}
