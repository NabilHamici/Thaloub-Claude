import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/open_progress.dart';
import 'core/system/immersive_mode.dart';
import 'core/system/orientation_lock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await OrientationLock.apply();
  await ImmersiveMode.enter();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  // The child's saved progress (SQLite), opened before the first frame.
  runApp(OsratounaApp(progress: await openDeviceProgress()));
}
