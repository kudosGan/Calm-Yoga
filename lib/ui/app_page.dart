import 'package:flutter/material.dart';

import '../config.dart';
import '../models/student.dart';
import 'app_scope.dart';
import 'teacher_avatar.dart';

const _menu = [
  ('/', 'Home', Icons.home_outlined),
  ('/calendar', 'Calendar', Icons.calendar_month_outlined),
  ('/poses', 'Poses', Icons.photo_library_outlined),
  ('/teacher', 'Teacher', null),
  ('/my-classes', 'My classes', Icons.self_improvement),
  ('/admin', 'Admin', Icons.manage_accounts_outlined),
];

/// A menu picture. The Teacher tab shows the teacher's face.
Widget _menuIcon(IconData? icon) =>
    icon == null ? const TeacherAvatar(radius: 12) : Icon(icon);

void goTo(BuildContext context, String route) =>
    Navigator.of(context).pushNamedAndRemoveUntil(route, (_) => false);

/// The frame around every page: title, the one menu and a readable column.
/// The menu is at the bottom on phones and at the side on wider screens.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.route, required this.children});

  final String route;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 700;
    final index = _menu.indexWhere((item) => item.$1 == route);

    final content = ListView(
      padding: EdgeInsets.all(wide ? 32 : 16),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TeacherAvatar(radius: 18),
            SizedBox(width: 10),
            Flexible(child: Text(siteName, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Get the app',
            onPressed: () => goTo(context, '/install'),
            icon: const Icon(Icons.qr_code_2),
          ),
          ValueListenableBuilder<AppUser?>(
            valueListenable: repository.user,
            builder: (context, user, _) => TextButton(
              onPressed: () async {
                if (user == null) {
                  goTo(context, '/login');
                } else {
                  await repository.logOut();
                  if (context.mounted) goTo(context, '/');
                }
              },
              child: Text(user == null ? 'Log in' : 'Log out'),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: index < 0 ? null : index,
                    labelType: NavigationRailLabelType.all,
                    scrollable: true,
                    onDestinationSelected: (i) => goTo(context, _menu[i].$1),
                    destinations: [
                      for (final (_, label, icon) in _menu)
                        NavigationRailDestination(
                          icon: _menuIcon(icon),
                          label: Text(label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBarTheme(
              // Six items: slightly smaller labels keep each on one line.
              data: NavigationBarThemeData(
                labelTextStyle: WidgetStatePropertyAll(
                  TextStyle(
                    fontSize: width < 420 ? 11 : 12,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              child: NavigationBar(
                // Enroll and Log in are not menu items; keep Home highlighted.
                selectedIndex: index < 0 ? 0 : index,
                onDestinationSelected: (i) => goTo(context, _menu[i].$1),
                destinations: [
                  for (final (_, label, icon) in _menu)
                    NavigationDestination(icon: _menuIcon(icon), label: label),
                ],
              ),
            ),
    );
  }
}
