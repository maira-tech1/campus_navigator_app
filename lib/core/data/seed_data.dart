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

const _seedSections = [
  _SeedSection('Lecture Rooms', 'lecture', [
    _SeedLocation(
      name: 'Room A-101',
      building: 'Academic Block A',
      floor: 'Ground',
      room: 'A-101',
      description:
          'Large lecture room on the ground floor, facing the main lawn.',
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
    _SeedLocation(
      name: 'Room B-204',
      building: 'Academic Block B',
      floor: '2nd',
      room: 'B-204',
      description:
          'Lecture room on the 2nd floor, third door on the right from the stairs.',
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
      destNote: 'Take the main stairs to the 2nd floor',
    ),
  ]),
  _SeedSection('Examination Halls', 'exam', [
    _SeedLocation(
      name: 'Main Examination Hall',
      building: 'Admin Block',
      floor: 'Ground',
      description:
          'Main hall for midterm and final exams. Seating plans are posted at the entrance.',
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
      name: 'Exam Hall 2',
      building: 'Academic Block C',
      floor: '1st',
      room: 'C-110',
      description:
          'Smaller exam hall on the 1st floor, used for quizzes and repeat papers.',
      east: 135,
      north: 53,
    ),
  ]),
  _SeedSection("Teachers' Offices", 'office', [
    _SeedLocation(
      name: 'HoD Computer Science Office',
      building: 'Academic Block B',
      floor: '1st',
      room: 'B-115',
      personName: 'Head of Department (CS)',
      description:
          'Visit during office hours for approvals, course changes and department queries.',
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
      destNote: 'Office is at the end of the 1st floor corridor',
    ),
    _SeedLocation(
      name: 'Faculty Office A-112',
      building: 'Academic Block A',
      floor: '1st',
      room: 'A-112',
      personName: 'Dr. Ahmed Raza',
      description:
          'Faculty office on the 1st floor. Office hours are listed on the door.',
      east: -52,
      north: 62,
    ),
  ]),
  _SeedSection('Labs', 'lab', [
    _SeedLocation(
      name: 'Computer Lab 3',
      building: 'Academic Block C',
      floor: 'Ground',
      room: 'C-003',
      description:
          'Computer lab with 40 workstations, used for programming classes.',
      east: 112,
      north: 15,
      waypoints: [
        _SeedPoint(11, -232),
        _SeedPoint(16, -191),
        _SeedPoint(23, -115),
        _SeedPoint(35, -13, 'Turn right onto the footpath'),
        _SeedPoint(95, -15),
      ],
      destNote: 'Lab entrance is at the back of Block C',
    ),
    _SeedLocation(
      name: 'Electronics Lab',
      building: 'Academic Block A',
      floor: 'Ground',
      room: 'A-010',
      description:
          'Electronics and circuits lab. Bring your lab manual and student card.',
      east: -65,
      north: -5,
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
/// (4 sections, 8 locations, 5 routes). [newKey] returns a fresh push key.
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
