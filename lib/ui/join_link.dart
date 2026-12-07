import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../logic/booking_rules.dart';

/// Opens an address outside the app, or says so if that fails.
Future<void> openOutside(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    opened = false;
  }
  if (!opened) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open it on this device.')),
    );
  }
}

/// A class link as text, with buttons to join and to copy it.
class JoinLink extends StatelessWidget {
  const JoinLink(this.link, {super.key, required this.label});

  final String link;
  final String label;

  @override
  Widget build(BuildContext context) {
    final uri = openableLink(link);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        SelectableText(link),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            if (uri != null)
              FilledButton(
                onPressed: () => openOutside(context, uri),
                child: const Text('Join class'),
              ),
            OutlinedButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: link));
                messenger.showSnackBar(
                  const SnackBar(content: Text('Link copied.')),
                );
              },
              child: const Text('Copy link'),
            ),
          ],
        ),
      ],
    );
  }
}
