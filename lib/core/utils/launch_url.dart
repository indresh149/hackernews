import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] in the platform browser. Shows a Snackbar on the supplied
/// [messenger] if the URL is malformed or no application can handle it.
Future<void> launchExternalUrl(
  String? url, {
  required ScaffoldMessengerState messenger,
}) async {
  if (url == null || url.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(content: Text('No link to open.')),
    );
    return;
  }
  final uri = Uri.tryParse(url);
  if (uri == null) {
    messenger.showSnackBar(
      const SnackBar(content: Text('That link looks malformed.')),
    );
    return;
  }
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open the link.')),
    );
  }
}
