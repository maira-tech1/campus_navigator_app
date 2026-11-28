import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'features/mode/app_prefs.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android's google-services plugin already creates native [DEFAULT]; the
  // Dart side doesn't see it in Firebase.apps, so init throws duplicate-app.
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
  }
  final db = DefaultFirebaseOptions.database;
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
