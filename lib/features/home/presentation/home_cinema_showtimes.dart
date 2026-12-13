import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';

Uri homeCinemaShowtimesUri(String title) => Uri.https(
    'www.google.com', '/search', {'q': '${title.trim()} cinema times near me'});

Future<void> openHomeShowtimes(BuildContext context, String title) async {
  try {
    if (await launchUrl(homeCinemaShowtimesUri(title),
        mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {
    // Keep film details available when the browser cannot open.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.error,
        content: const Text('Couldn’t open showtimes. Please try again.')));
  }
}
