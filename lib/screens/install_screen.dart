import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../config.dart';
import '../logic/install_address.dart';
import '../ui/app_page.dart';
import '../ui/install/install_prompt.dart';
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

/// Install on this device, or scan the QR code to get it on another one.
class InstallScreen extends StatefulWidget {
  const InstallScreen({super.key});

  @override
  State<InstallScreen> createState() => _InstallScreenState();
}

class _InstallScreenState extends State<InstallScreen> {
  late final void Function() _stopListening;

  @override
  void initState() {
    super.initState();
    // The browser may offer to install a moment after the page opens.
    _stopListening = onInstallChange(() => setState(() {}));
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }

  List<Widget> _thisDevice() => switch (installState()) {
    InstallState.ready => [
      FilledButton.icon(
        onPressed: install,
        icon: const Icon(Icons.install_mobile),
        label: const Text('Install $siteName'),
      ),
      const SizedBox(height: 24),
    ],
    InstallState.ios => const [
      Message(
        'To install on this iPhone or iPad: tap the Share button, then '
        '"Add to Home Screen".',
      ),
      SizedBox(height: 24),
    ],
    InstallState.installed => const [
      Message('$siteName is installed on this device.'),
      SizedBox(height: 24),
    ],
    InstallState.manual => const [],
  };

  @override
  Widget build(BuildContext context) {
    final address = installAddress(configured: appAddress, current: Uri.base);

    return AppPage(
      route: '/install',
      children: [
        const Heading('Get the app'),
        ..._thisDevice(),
        if (address == null)
          const Message(
            'The QR code will appear here once the website is online.',
          )
        else ...[
          const Text('For another phone, scan this with its camera.'),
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
