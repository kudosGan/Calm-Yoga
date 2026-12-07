import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../config.dart';
import '../logic/install_address.dart';
import '../ui/app_page.dart';
import '../ui/widgets.dart';

const _steps = [
  (
    'iPhone or iPad',
    'Open the page in Safari, tap Share, then "Add to Home Screen".',
  ),
  ('Android', 'Open the page in Chrome, tap the menu, then "Install app".'),
  (
    'Computer',
    'Open the page in Chrome or Edge, then use the install button in the '
        'address bar.',
  ),
];

/// A QR code that opens the app on another device, and how to install it.
class InstallScreen extends StatelessWidget {
  const InstallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final address = installAddress(configured: appAddress, current: Uri.base);

    return AppPage(
      route: '/install',
      children: [
        const Heading('Get the app'),
        if (address == null)
          const Message(
            'The QR code will appear here once the website is online.',
          )
        else ...[
          const Text('Scan this with your phone camera.'),
          const SizedBox(height: 12),
          Center(
            child: QrImageView(
              data: address,
              size: 260,
              // Dark on white, so every camera can read it.
              backgroundColor: Colors.white,
              semanticsLabel: 'QR code that opens $siteName',
            ),
          ),
          const SizedBox(height: 8),
          Center(child: SelectableText(address)),
        ],
        const SizedBox(height: 24),
        for (final (device, how) in _steps)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(title: Text(device), subtitle: Text(how)),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => goTo(context, '/'),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Back to Home'),
        ),
      ],
    );
  }
}
