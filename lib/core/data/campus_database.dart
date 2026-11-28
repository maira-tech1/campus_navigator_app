import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../firebase_options.dart';

/// Initialises Firebase once. On Android the google-services plugin may have
/// already created the [DEFAULT] app natively; reuse it instead of crashing
/// with `duplicate-app` (that crash left the app on a blank screen).
Future<void> initFirebase() async {
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
  }
}

/// The one Realtime Database instance the app uses. The URL is explicit so it
/// works even when the native default app was created without it.
FirebaseDatabase campusDatabase() => FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: DefaultFirebaseOptions.currentPlatform.databaseURL,
    );
