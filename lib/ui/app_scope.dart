import 'package:flutter/widgets.dart';

import '../repository/yoga_repository.dart';

/// Hands the repository to any screen below.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.repository, required super.child});

  final YogaRepository repository;

  static YogaRepository of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.repository;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      repository != oldWidget.repository;
}
