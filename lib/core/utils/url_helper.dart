/// Pure URL helpers used in list rows and detail headers.
class UrlHelper {
  UrlHelper._();

  /// Returns the registrable host stripped of `www.` so list rows can show
  /// `(github.com)` next to the title in the same way the HN web UI does.
  ///
  /// Returns `null` if [url] cannot be parsed as an absolute URL.
  static String? prettyHost(String? url) {
    if (url == null || url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority) return null;
    final host = uri.host;
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  /// Returns Google's S2 favicon URL for [url]'s host, or `null` if [url] is
  /// not parseable. Used as a tiny visual marker beside list items.
  static String? faviconUrl(String? url, {int size = 64}) {
    final host = prettyHost(url);
    if (host == null) return null;
    return 'https://www.google.com/s2/favicons?sz=$size&domain=$host';
  }
}
