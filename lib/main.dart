import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final db = FirebaseDatabase.instance;
  db.setPersistenceEnabled(true); // offline cache, before first use
  for (final p in ['sections', 'locations', 'routes']) {
    db.ref(p).keepSynced(true); // NOT the root: visitors cannot read /visits
  }
  runApp(const ProviderScope(child: App()));
}
