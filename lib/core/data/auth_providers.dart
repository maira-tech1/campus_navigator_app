import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';

final authStateProvider = StreamProvider<User?>(
  (ref) => FirebaseAuth.instance.authStateChanges(),
);

/// True when the signed-in user is the configured admin.
final isAdminProvider = Provider<bool>((ref) {
  final email = ref.watch(authStateProvider).value?.email;
  return email != null &&
      email.toLowerCase() == AppConfig.adminEmail.toLowerCase();
});

/// Notifies GoRouter to re-run its redirect whenever auth state changes.
final authRefreshListenableProvider = Provider<Listenable>((ref) {
  final notifier = _AuthRefreshNotifier(FirebaseAuth.instance.authStateChanges());
  ref.onDispose(notifier.dispose);
  return notifier;
});

class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Stream<User?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<User?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
