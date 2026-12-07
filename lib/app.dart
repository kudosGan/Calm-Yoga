import 'package:flutter/material.dart';

import 'config.dart';
import 'repository/yoga_repository.dart';
import 'screens/account_screens.dart';
import 'screens/admin_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/home_screen.dart';
import 'screens/install_screen.dart';
import 'screens/my_classes_screen.dart';
import 'screens/poses_screen.dart';
import 'screens/teacher_screen.dart';
import 'ui/app_scope.dart';
import 'ui/theme.dart';

class YogaApp extends StatelessWidget {
  const YogaApp({super.key, required this.repository});

  final YogaRepository repository;

  static final _pages = <String, Widget Function()>{
    '/': HomeScreen.new,
    '/calendar': CalendarScreen.new,
    '/poses': PosesScreen.new,
    '/teacher': TeacherScreen.new,
    '/install': InstallScreen.new,
    '/my-classes': MyClassesScreen.new,
    '/admin': AdminScreen.new,
    '/enroll': EnrollScreen.new,
    '/login': LoginScreen.new,
  };

  Route<void> _route(RouteSettings settings) {
    final page = _pages[settings.name] ?? HomeScreen.new;
    return MaterialPageRoute(settings: settings, builder: (_) => page());
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      repository: repository,
      child: MaterialApp(
        title: siteName,
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        onGenerateRoute: _route,
        // A web address like /calendar opens just that page.
        onGenerateInitialRoutes: (name) => [_route(RouteSettings(name: name))],
      ),
    );
  }
}
