import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../features/admin/auth/admin_login_screen.dart';
import '../features/admin/locations/admin_locations_screen.dart';
import '../features/admin/locations/location_form_screen.dart';
import '../features/admin/locations/map_picker_screen.dart';
import '../features/admin/routes/route_editor_screen.dart';
import '../features/admin/sections/admin_sections_screen.dart';
import '../features/admin/visitors/visitor_log_screen.dart';

/// Admin mode routes (Member A). Every path starts with /admin.
/// The auth redirect lives in app_router.dart.
final List<RouteBase> adminRoutes = [
  GoRoute(
    path: '/admin/login',
    builder: (_, _) => const AdminLoginScreen(),
  ),
  GoRoute(
    path: '/admin',
    builder: (_, _) => const AdminSectionsScreen(),
    routes: [
      GoRoute(
        path: 'sections/:sid',
        builder: (_, state) =>
            AdminLocationsScreen(sectionId: state.pathParameters['sid']!),
      ),
      // 'new' is declared before ':id' so it is never read as an id.
      GoRoute(
        path: 'locations/new',
        builder: (_, state) => LocationFormScreen(
          initialSectionId: state.uri.queryParameters['sid'],
        ),
      ),
      GoRoute(
        path: 'locations/:id/edit',
        builder: (_, state) =>
            LocationFormScreen(locationId: state.pathParameters['id']),
      ),
      GoRoute(
        path: 'locations/:id/route',
        builder: (_, state) =>
            RouteEditorScreen(locationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: 'visitors',
        builder: (_, _) => const VisitorLogScreen(),
      ),
      GoRoute(
        path: 'pick-location',
        builder: (_, state) =>
            MapPickerScreen(initial: state.extra as LatLng?),
      ),
    ],
  ),
];
