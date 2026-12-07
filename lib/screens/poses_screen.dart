import 'package:flutter/material.dart';

import '../ui/app_page.dart';
import '../ui/pose_gallery.dart';
import '../ui/widgets.dart';

class PosesScreen extends StatelessWidget {
  const PosesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final backHome = Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: () => goTo(context, '/'),
        icon: const Icon(Icons.arrow_back),
        label: const Text('Back to Home'),
      ),
    );

    return AppPage(
      route: '/poses',
      children: [
        backHome,
        const SizedBox(height: 8),
        const Text('Tap a picture to see it larger.'),
        const SizedBox(height: 16),
        const Heading('Sun salutation'),
        const PoseGallery(sunSalutation, numbered: true),
        const SizedBox(height: 24),
        const Heading('Standing poses'),
        const PoseGallery(standingPoses),
        const SizedBox(height: 24),
        const Heading('Floor and balance poses'),
        const PoseGallery(floorPoses),
        const SizedBox(height: 24),
        backHome,
      ],
    );
  }
}
