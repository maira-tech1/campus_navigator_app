import 'package:go_router/go_router.dart';

import '../features/mode/visitor_name_screen.dart';
import '../features/visitor/details/details_screen.dart';
import '../features/visitor/home/visitor_home_screen.dart';
import '../features/visitor/navigation/logic/nav_models.dart';
import '../features/visitor/navigation/ui/navigation_screen.dart';
import '../features/visitor/search/search_screen.dart';
import '../features/visitor/sections/visitor_section_screen.dart';

/// Visitor mode routes (Member B). Every path starts with /visitor.
/// Path and query parameters only (no `extra`), so state survives a restart.
final List<RouteBase> visitorRoutes = [
  GoRoute(
    path: '/visitor/welcome',
    builder: (_, _) => const VisitorNameScreen(),
  ),
  GoRoute(
    path: '/visitor',
    builder: (_, _) => const VisitorHomeScreen(),
    routes: [
      GoRoute(
        path: 'search',
        builder: (_, _) => const SearchScreen(),
      ),
      GoRoute(
        path: 'sections/:sid',
        builder: (_, state) => VisitorSectionScreen(sectionId: state.pathParameters['sid']!),
      ),
      GoRoute(
        path: 'locations/:id',
        builder: (_, state) => DetailsScreen(locationId: state.pathParameters['id']!),
        routes: [
          // /visitor/locations/:id/navigate?start=route|gps&sim=1|0
          GoRoute(
            path: 'navigate',
            builder: (_, state) {
              final query = state.uri.queryParameters;
              return NavigationScreen(
                locationId: state.pathParameters['id']!,
                startMode: StartMode.fromQuery(query['start']),
                simulate: (query['sim'] ?? '1') == '1',
              );
            },
          ),
        ],
      ),
    ],
  ),
];
