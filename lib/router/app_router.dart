import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/data/auth_providers.dart';
import '../features/mode/app_prefs.dart';
import '../features/mode/mode_select_screen.dart';
import 'admin_routes.dart';
import 'visitor_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final lastMode = AppMode.fromPrefs(ref.read(sharedPreferencesProvider));
  return GoRouter(
    initialLocation: lastMode?.entryPath ?? '/',
    refreshListenable: ref.watch(authRefreshListenableProvider),
    redirect: (context, state) {
      final path = state.matchedLocation;
      // currentUser is sync; the stream provider can lag a frame behind login.
      final email = FirebaseAuth.instance.currentUser?.email;
      final isAdmin = email != null &&
          email.toLowerCase() == AppConfig.adminEmail.toLowerCase();
      if (path.startsWith('/admin') && path != '/admin/login' && !isAdmin) {
        return '/admin/login';
      }
      if (path == '/admin/login' && isAdmin) return '/admin';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const ModeSelectScreen()),
      ...adminRoutes,
      ...visitorRoutes,
    ],
  );
});
