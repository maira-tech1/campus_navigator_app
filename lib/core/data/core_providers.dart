import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/campus_location.dart';
import '../models/campus_route.dart';
import '../models/section.dart';
import '../models/visit.dart';
import 'campus_repository.dart';

final campusRepositoryProvider = Provider<CampusRepository>(
  (ref) => CampusRepository(FirebaseDatabase.instance),
);

final sectionsProvider = StreamProvider<List<Section>>(
  (ref) => ref.watch(campusRepositoryProvider).watchSections(),
);

final locationsProvider = StreamProvider<List<CampusLocation>>(
  (ref) => ref.watch(campusRepositoryProvider).watchLocations(),
);

final routesProvider = StreamProvider<Map<String, CampusRoute>>(
  (ref) => ref.watch(campusRepositoryProvider).watchRoutes(),
);

final connectedProvider = StreamProvider<bool>(
  (ref) => ref.watch(campusRepositoryProvider).watchConnected(),
);

final sectionByIdProvider = Provider.family<Section?, String>((ref, id) {
  final sections = ref.watch(sectionsProvider).value;
  if (sections == null) return null;
  for (final s in sections) {
    if (s.id == id) return s;
  }
  return null;
});

final locationByIdProvider =
    Provider.family<CampusLocation?, String>((ref, id) {
  final locations = ref.watch(locationsProvider).value;
  if (locations == null) return null;
  for (final l in locations) {
    if (l.id == id) return l;
  }
  return null;
});

/// Locations in one section, sorted by name. Keeps loading/error state.
final locationsBySectionProvider =
    Provider.family<AsyncValue<List<CampusLocation>>, String>(
  (ref, sectionId) => ref.watch(locationsProvider).whenData(
        (all) => [
          for (final l in all)
            if (l.sectionId == sectionId) l,
        ],
      ),
);

/// sectionId -> number of locations. Empty while loading.
final locationCountsProvider = Provider<Map<String, int>>((ref) {
  final locations = ref.watch(locationsProvider).value;
  if (locations == null) return const {};
  final counts = <String, int>{};
  for (final l in locations) {
    counts[l.sectionId] = (counts[l.sectionId] ?? 0) + 1;
  }
  return counts;
});

final routeForLocationProvider =
    Provider.family<CampusRoute?, String>((ref, locationId) {
  return ref.watch(routesProvider).value?[locationId];
});

/// Admin only (rules deny reads to everyone else).
final visitsProvider = StreamProvider<List<Visit>>(
  (ref) => ref.watch(campusRepositoryProvider).watchVisits(),
);
