import 'package:flutter/material.dart';

import 'app.dart';
import 'repository/local_repository.dart';
import 'repository/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(YogaApp(repository: await LocalRepository.open(DeviceStorage())));
}
