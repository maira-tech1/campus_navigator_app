import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/data/campus_database.dart';
import 'features/mode/app_prefs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase();
  final db = campusDatabase();
  db.setPersistenceEnabled(true); // offline cache, before first use
  for (final p in ['sections', 'locations', 'routes']) {
    db.ref(p).keepSynced(true); // NOT the root: visitors cannot read /visits
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: const App(),
  ));
}
