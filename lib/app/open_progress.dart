import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../data/local_store/sqlite_progress_store.dart';
import '../data/repositories/progress_repository.dart';
import 'app.dart';

/// File name of the on-device progress database.
const String kProgressDbName = 'osratouna_progress.db';

/// Opens the child's saved progress: SQLite in the app's support folder,
/// which survives app updates. Developer launch flags never open it — they
/// run on an isolated in-memory store (see [OsratounaApp]). Returns null if
/// the store cannot be opened at all; the app still starts, without saving.
Future<ProgressRepository?> openDeviceProgress() async {
  if (OsratounaApp.devLaunchProgress != null) {
    debugPrint('[Progress] developer launch flag: isolated in-memory QA store');
    return null;
  }
  try {
    final String dir = (await getApplicationSupportDirectory()).path;
    final SqliteProgressStore store = await SqliteProgressStore.open(factory: databaseFactory, path: '$dir/$kProgressDbName');
    if (store.recovery != null) {
      debugPrint('[Progress] previous database moved aside: ${store.recovery!.movedTo} (${store.recovery!.reason})');
    }
    final ProgressRepository repo = ProgressRepository(store);
    await repo.init();
    debugPrint('[Progress] opened $dir/$kProgressDbName: ${repo.profiles.length} profile(s), '
        'progress ${repo.pathProgress}, stars ${repo.pathStars}, interrupted ${repo.interruptedAtLaunch}');
    return repo;
  } catch (e) {
    debugPrint('[Progress] could not open the progress store: $e — progress will not be saved');
    return null;
  }
}
