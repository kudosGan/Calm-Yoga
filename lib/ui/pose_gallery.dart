import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// (file name, English name, Sanskrit name)
typedef Pose = (String, String, String);

/// In practice order.
const sunSalutation = <Pose>[
  ('prayer', 'Prayer pose', 'Pranamasana'),
  ('raised_arms', 'Raised arms', 'Hasta Uttanasana'),
  ('forward_fold', 'Forward bend', 'Uttanasana'),
  ('low_lunge', 'Low lunge', 'Ashwa Sanchalanasana'),
  ('plank', 'Plank', 'Phalakasana'),
  ('knees_down', 'Knees down', ''),
  ('cobra', 'Cobra', 'Bhujangasana'),
  ('downward_dog', 'Downward dog', 'Adho Mukha Svanasana'),
  ('rest', 'Rest', 'Savasana'),
];

const standingPoses = <Pose>[
  ('warrior_two', 'Warrior II', 'Virabhadrasana II'),
  ('warrior_two_2', 'Warrior II (2)', 'Virabhadrasana II'),
  ('tree', 'Tree', 'Vrikshasana'),
  ('triangle', 'Triangle', 'Trikonasana'),
];

const floorPoses = <Pose>[
  ('cat', 'Cat', 'Marjaryasana'),
  ('cow', 'Cow', 'Bitilasana'),
  ('child', "Child's pose", 'Balasana'),
  ('seated_forward_bend', 'Seated forward bend', 'Paschimottanasana'),
  ('pigeon', 'Pigeon', 'Kapotasana'),
  ('bridge', 'Bridge', 'Setu Bandhasana'),
  ('bow', 'Bow', 'Dhanurasana'),
  ('camel', 'Camel', 'Ustrasana'),
  ('boat', 'Boat', 'Navasana'),
  ('crow', 'Crow', 'Bakasana'),
];

/// Every pose in page order, for moving left and right in the large view.
const _allPoses = [...sunSalutation, ...standingPoses, ...floorPoses];

/// Small thumbnails. The larger picture is loaded only when tapped.
class PoseGallery extends StatelessWidget {
  const PoseGallery(this.poses, {super.key, this.numbered = false});

  final List<Pose> poses;
  final bool numbered;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 600;
      final count = wide ? 3 : 2;
      final gap = wide ? 16.0 : 8.0;
      // Rounded down so a full row always fits.
      final width = ((box.maxWidth - gap * (count - 1)) / count)
          .floorToDouble();
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (index, pose) in poses.indexed)
            SizedBox(
              width: width,
              child: _Thumbnail(
                label: numbered ? '${index + 1}. ${pose.$2}' : pose.$2,
                pose: pose,
              ),
            ),
        ],
      );
    },
  );
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.label, required this.pose});

  final String label;
  final Pose pose;

  @override
  Widget build(BuildContext context) {
    final (file, _, _) = pose;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => _LargePictures(start: _allPoses.indexOf(pose)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 3 / 2,
              child: Image.asset(
                'assets/images/poses/thumbs/$file.jpg',
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            // Room for two lines, so every tile is the same height.
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(14) * 3,
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The large picture. Arrows, swiping and arrow keys move to the next one.
class _LargePictures extends StatefulWidget {
  const _LargePictures({required this.start});

  final int start;

  @override
  State<_LargePictures> createState() => _LargePicturesState();
}

class _LargePicturesState extends State<_LargePictures> {
  late int _index = widget.start;
  late final _pages = PageController(initialPage: widget.start);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _move(int step) {
    final next = _index + step;
    // Jumps straight there: no animation, and only that picture loads.
    if (next >= 0 && next < _allPoses.length) _pages.jumpToPage(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final (_, name, sanskrit) = _allPoses[_index];

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _move(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _move(1),
      },
      child: Focus(
        autofocus: true,
        child: Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(name, style: theme.titleLarge),
                  // A space keeps the height steady without a Sanskrit name.
                  Text(sanskrit.isEmpty ? ' ' : sanskrit),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 3 / 2,
                      child: PageView.builder(
                        controller: _pages,
                        // Lets a mouse drag the picture too.
                        scrollBehavior: const MaterialScrollBehavior().copyWith(
                          dragDevices: PointerDeviceKind.values.toSet(),
                        ),
                        onPageChanged: (index) =>
                            setState(() => _index = index),
                        itemCount: _allPoses.length,
                        itemBuilder: (context, index) {
                          final (file, name, _) = _allPoses[index];
                          return Image.asset(
                            'assets/images/poses/$file.jpg',
                            fit: BoxFit.cover,
                            semanticLabel:
                                'Gold figurine showing the $name pose',
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Previous picture',
                        iconSize: 32,
                        onPressed: _index == 0 ? null : () => _move(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text('${_index + 1} of ${_allPoses.length}'),
                      IconButton.filledTonal(
                        tooltip: 'Next picture',
                        iconSize: 32,
                        onPressed: _index == _allPoses.length - 1
                            ? null
                            : () => _move(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
