import 'package:firebase_database/firebase_database.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../geo/geo_utils.dart';
import '../models/waypoint.dart';

/// Sample campus (contract 8.4). Offsets are metres (east, north) from
/// [AppConfig.campusCenter].
class _SeedSection {
  const _SeedSection(this.name, this.iconKey, this.locations);
  final String name;
  final String iconKey;
  final List<_SeedLocation> locations;
}

class _SeedLocation {
  const _SeedLocation({
    required this.name,
    required this.building,
    this.floor,
    this.room,
    this.personName,
    required this.description,
    required this.east,
    required this.north,
    this.waypoints = const [],
    this.destNote,
  });

  final String name;
  final String building;
  final String? floor;
  final String? room;
  final String? personName;
  final String description;
  final double east;
  final double north;

  /// Points between Main Gate and the destination. Empty means no route.
  final List<_SeedPoint> waypoints;
  final String? destNote;
}

class _SeedPoint {
  const _SeedPoint(this.east, this.north, [this.note]);
  final double east;
  final double north;
  final String? note;
}

// Layout traced from OpenStreetMap (campus way 235671345): Main Gate is the
// south end of the main service road; pins sit on real building footprints
// and routes follow the mapped service roads and footways.
const _mainGate = _SeedPoint(-5, -270);

// Names, people and room details come from public CUI Wah sources (campus
// contact directory FA24, ORIC contact page, CUI news, HEC lab list). OSM
// buildings are unnamed, so which footprint holds which block is an estimate:
// correct a pin in Admin mode (Edit location > Pick on map) on site.
const _seedSections = [
  _SeedSection('Lecture Rooms', 'lecture', [
    _SeedLocation(
      name: 'Lecture Theaters, Academic Block-I',
      building: 'Academic Block-I',
      floor: 'Ground',
      description:
          'New 125,000 sq ft block, in use since Spring 2025, with lecture theaters and classrooms.',
      east: 62,
      north: 106,
      waypoints: [
        _SeedPoint(11, -232),
        _SeedPoint(16, -191),
        _SeedPoint(23, -115),
        _SeedPoint(35, -13),
        _SeedPoint(39, 25),
        _SeedPoint(-1, 42),
        _SeedPoint(9, 131),
      ],
      destNote: 'Academic Block-I is the large new block ahead',
    ),
    _SeedLocation(
      name: 'ECE Classrooms',
      building: 'Electrical & Computer Engineering Block',
      floor: 'Ground',
      description:
          'Classrooms for the Electrical and Computer Engineering programmes.',
      east: -58,
      north: 17,
      waypoints: [
        _SeedPoint(11, -232),
        _SeedPoint(16, -191),
        _SeedPoint(23, -115),
        _SeedPoint(-18, -104),
        _SeedPoint(-7, -4, 'Turn left at the main lawn'),
      ],
    ),
  ]),
  _SeedSection('Labs', 'lab', [
    _SeedLocation(
      name: 'Electronics Lab',
      building: 'Electrical & Computer Engineering Block',
      floor: 'Ground',
      description:
          "One of the department's major labs, with the Microprocessor, VLSI and DSP labs.",
      east: -65,
      north: -5,
      waypoints: [
        _SeedPoint(11, -232),
        _SeedPoint(16, -191),
        _SeedPoint(23, -115),
        _SeedPoint(-18, -104),
        _SeedPoint(-7, -4, 'Turn left at the main lawn'),
      ],
      destNote: 'The labs are on the ground floor',
    ),
    _SeedLocation(
      name: 'Electrical Machine and Power Lab',
      building: 'Electrical & Computer Engineering Block',
      floor: 'Ground',
      description:
          'Electrical machines and power systems lab, listed by HEC as a research facility.',
      east: -61,
      north: 86,
    ),
  ]),
  _SeedSection("Teachers' Offices", 'office', [
    _SeedLocation(
      name: 'HoD Electrical & Computer Engineering',
      building: 'Electrical & Computer Engineering Block',
      floor: '1st',
      personName: 'Prof. Dr. Muhammad Naeem',
      description:
          'Office of the Head of the Electrical & Computer Engineering department.',
      east: -52,
      north: 62,
      waypoints: [
        _SeedPoint(11, -232),
        _SeedPoint(16, -191),
        _SeedPoint(23, -115),
        _SeedPoint(-18, -104),
        _SeedPoint(-7, -4, 'Turn left at the main lawn'),
      ],
      destNote: 'Take the stairs to the 1st floor',
    ),
    _SeedLocation(
      name: 'HoD Computer Science',
      building: 'New Faculty Block',
      personName: 'Prof. Dr. Sheraz Anjum',
      description:
          'Office of the Head of the Computer Science department. Ask at the department office for the room.',
      east: 9,
      north: -63,
    ),
    _SeedLocation(
      name: 'HoD Civil Engineering',
      building: 'Civil Engineering Block',
      personName: 'Hassan Ashraf',
      description: 'Office of the Head of the Civil Engineering department.',
      east: 112,
      north: 15,
    ),
  ]),
  _SeedSection('Administration', 'other', [
    _SeedLocation(
      name: "Campus Director's Office",
      building: 'Admin Block',
      personName: 'Prof. Dr. Muhammad Abid',
      description:
          'Office of the Director, CUI Wah Campus. Visitors report at the Admin Block reception.',
      east: -120,
      north: -76,
      waypoints: [
        _SeedPoint(11, -232),
        _SeedPoint(16, -191),
        _SeedPoint(23, -115),
        _SeedPoint(-18, -104, 'Turn left towards the Admin Block'),
      ],
    ),
    _SeedLocation(
      name: 'ORIC Office',
      building: 'Admin Block',
      floor: 'Ground',
      room: '18',
      description:
          'Office of Research, Innovation and Commercialization: research grants, industry links and patents.',
      east: -127,
      north: -76,
    ),
  ]),
  _SeedSection('Library', 'library', [
    _SeedLocation(
      name: 'Campus Library',
      building: 'Academic Block-I',
      floor: 'Ground',
      description:
          'Library and study hall for students, faculty and staff. The help desk is at the entrance.',
      east: 70,
      north: 100,
      waypoints: [
        _SeedPoint(11, -232),
        _SeedPoint(16, -191),
        _SeedPoint(23, -115),
        _SeedPoint(35, -13),
        _SeedPoint(39, 25),
        _SeedPoint(-1, 42),
        _SeedPoint(9, 131),
      ],
      destNote: 'The help desk is at the library entrance',
    ),
  ]),
];

LatLng _at(double east, double north) =>
    GeoUtils.offset(AppConfig.campusCenter, east, north);

Map<String, Object?> _wp(double east, double north, [String? note]) {
  final p = _at(east, north);
  return Waypoint(lat: p.latitude, lng: p.longitude, note: note).toMap();
}

/// Builds one multi-path update that writes the whole sample campus
/// (5 sections, 10 locations, 6 routes). [newKey] returns a fresh push key.
Map<String, Object?> buildSeedUpdate(String Function() newKey) {
  final update = <String, Object?>{};
  final baseOrder = DateTime.now().millisecondsSinceEpoch;

  for (var i = 0; i < _seedSections.length; i++) {
    final s = _seedSections[i];
    final sectionId = newKey();
    update['sections/$sectionId'] = {
      'name': s.name,
      'iconKey': s.iconKey,
      'order': baseOrder + i,
      'createdAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    };

    for (final l in s.locations) {
      final locationId = newKey();
      final dest = _at(l.east, l.north);
      update['locations/$locationId'] = {
        'sectionId': sectionId,
        'name': l.name,
        'building': l.building,
        if (l.floor != null) 'floor': l.floor,
        if (l.room != null) 'room': l.room,
        if (l.personName != null) 'personName': l.personName,
        'description': l.description,
        'lat': dest.latitude,
        'lng': dest.longitude,
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      };

      if (l.waypoints.isNotEmpty) {
        update['routes/$locationId'] = {
          'startName': AppConfig.defaultStartName,
          'source': 'manual',
          'waypoints': [
            _wp(_mainGate.east, _mainGate.north),
            for (final w in l.waypoints) _wp(w.east, w.north, w.note),
            _wp(l.east, l.north, l.destNote),
          ],
          'updatedAt': ServerValue.timestamp,
        };
      }
    }
  }
  return update;
}
