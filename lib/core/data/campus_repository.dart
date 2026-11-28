import 'package:firebase_database/firebase_database.dart';

import '../models/campus_location.dart';
import '../models/campus_route.dart';
import '../models/section.dart';
import '../models/visit.dart';
import 'seed_data.dart';

/// The only class that talks to Firebase Realtime Database.
class CampusRepository {
  CampusRepository(this._db);

  final FirebaseDatabase _db;

  DatabaseReference get _sections => _db.ref('sections');
  DatabaseReference get _locations => _db.ref('locations');
  DatabaseReference get _routes => _db.ref('routes');
  DatabaseReference get _visits => _db.ref('visits');

  String _newKey() => _db.ref().push().key!;

  // ---------------------------------------------------------------- reads

  /// Sorted by order, then name (case-insensitive).
  Stream<List<Section>> watchSections() => _sections.onValue.map((event) {
        final list = _children(event.snapshot.value)
            .map((e) => Section.fromMap(e.key, e.value))
            .toList()
          ..sort((a, b) {
            final byOrder = a.order.compareTo(b.order);
            if (byOrder != 0) return byOrder;
            return a.name.toLowerCase().compareTo(b.name.toLowerCase());
          });
        return list;
      });

  /// Sorted by name (case-insensitive).
  Stream<List<CampusLocation>> watchLocations() =>
      _locations.onValue.map((event) {
        final list = _children(event.snapshot.value)
            .map((e) => CampusLocation.fromMap(e.key, e.value))
            .toList()
          ..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  /// Keyed by locationId.
  Stream<Map<String, CampusRoute>> watchRoutes() =>
      _routes.onValue.map((event) => {
            for (final e in _children(event.snapshot.value))
              e.key: CampusRoute.fromMap(e.key, e.value),
          });

  Stream<bool> watchConnected() =>
      _db.ref('.info/connected').onValue.map((e) => e.snapshot.value == true);

  // ------------------------------------------------------------- sections

  Future<String> createSection({
    required String name,
    required String iconKey,
  }) async {
    final ref = _sections.push();
    await ref.set({
      'name': name.trim(),
      'iconKey': iconKey,
      'order': DateTime.now().millisecondsSinceEpoch,
      'createdAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    });
    return ref.key!;
  }

  /// Updates name, iconKey and order. Keeps createdAt.
  Future<void> updateSection(Section s) => _sections.child(s.id).update({
        'name': s.name.trim(),
        'iconKey': s.iconKey,
        'order': s.order,
        'updatedAt': ServerValue.timestamp,
      });

  /// Deletes the section, its locations and their routes in one update.
  Future<void> deleteSectionCascade(String sectionId) async {
    final snap =
        await _locations.orderByChild('sectionId').equalTo(sectionId).get();
    final update = <String, Object?>{'sections/$sectionId': null};
    for (final e in _children(snap.value)) {
      update['locations/${e.key}'] = null;
      update['routes/${e.key}'] = null;
    }
    await _db.ref().update(update);
  }

  // ------------------------------------------------------------ locations

  /// A fresh location key, generated locally (works offline).
  String newLocationId() => _locations.push().key!;

  /// Creates the location when `l.id` is empty, otherwise updates it.
  /// Pass [newId] from [newLocationId] to know the id before the server acks.
  /// Returns the location id.
  Future<String> saveLocation(CampusLocation l, {String? newId}) async {
    final data = l.toMap()..['updatedAt'] = ServerValue.timestamp;
    if (l.id.isEmpty) {
      final ref = newId != null ? _locations.child(newId) : _locations.push();
      data.removeWhere((_, v) => v == null);
      data['createdAt'] = ServerValue.timestamp;
      await ref.set(data);
      return ref.key!;
    }
    // Nulls in update() remove cleared optional fields.
    await _locations.child(l.id).update(data);
    return l.id;
  }

  /// Deletes the location and its route in one update.
  Future<void> deleteLocation(String locationId) => _db.ref().update({
        'locations/$locationId': null,
        'routes/$locationId': null,
      });

  // --------------------------------------------------------------- routes

  Future<void> saveRoute(CampusRoute r) {
    final data = r.toMap()..['updatedAt'] = ServerValue.timestamp;
    return _routes.child(r.locationId).set(data);
  }

  Future<void> deleteRoute(String locationId) =>
      _routes.child(locationId).remove();

  // ----------------------------------------------------------------- seed

  /// Writes the sample campus (contract 8.4) in one multi-path update.
  Future<void> seedSampleCampus() =>
      _db.ref().update(buildSeedUpdate(_newKey));

  // --------------------------------------------------------------- visits

  /// Creates a visit record and returns its id.
  Future<String> logVisit(String name) async {
    final ref = _visits.push();
    final trimmed = name.trim();
    await ref.set({
      'name': trimmed.isEmpty
          ? 'Guest'
          : (trimmed.length > 40 ? trimmed.substring(0, 40) : trimmed),
      'at': ServerValue.timestamp,
    });
    return ref.key!;
  }

  Future<void> logNavigation(String visitId, CampusLocation l) =>
      _visits.child(visitId).child('navigations').push().set({
        'locationId': l.id,
        'locationName': l.name,
        'at': ServerValue.timestamp,
      });

  /// Newest first.
  Stream<List<Visit>> watchVisits({int limit = 200}) => _visits
          .orderByChild('at')
          .limitToLast(limit)
          .onValue
          .map((event) {
        final list = _children(event.snapshot.value)
            .map((e) => Visit.fromMap(e.key, e.value))
            .toList()
          ..sort((a, b) => b.at.compareTo(a.at));
        return list;
      });

  Future<void> clearVisits() => _visits.remove();

  // -------------------------------------------------------------- helpers

  /// Turns a snapshot value (Map of children, or List for numeric keys)
  /// into (key, childMap) pairs, skipping non-map children.
  static Iterable<MapEntry<String, Map<dynamic, dynamic>>> _children(
      Object? value) sync* {
    if (value is Map) {
      for (final e in value.entries) {
        final v = e.value;
        if (v is Map) yield MapEntry(e.key.toString(), v);
      }
    } else if (value is List) {
      for (var i = 0; i < value.length; i++) {
        final v = value[i];
        if (v is Map) yield MapEntry('$i', v);
      }
    }
  }
}
