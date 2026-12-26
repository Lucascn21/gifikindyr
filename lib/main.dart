import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'app/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  const options = WindowOptions(
    size: Size(1120, 740),
    minimumSize: Size(920, 620),
    center: true,
    title: 'Gifikindyr',
  );
  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  final dependencies = AppDependencies.create();
  runApp(GifikindyrApp(dependencies: dependencies));
}
