import 'package:latlong2/latlong.dart';

/// A place on campus (room, office, lab). Stored at `/locations/{id}`.
class CampusLocation {
  const CampusLocation({
    required this.id,
    required this.sectionId,
    required this.name,
    required this.building,
    this.floor,
    this.room,
    this.personName,
    this.description,
    required this.lat,
    required this.lng,
    this.imageUrl,
    this.updatedAt = 0,
  });

  /// Empty for a location that has not been saved yet.
  final String id;
  final String sectionId;
  final String name;
  final String building;
  final String? floor;
  final String? room;
  final String? personName;
  final String? description;
  final double lat;
  final double lng;
  final String? imageUrl;

  /// Milliseconds since epoch.
  final int updatedAt;

  LatLng get point => LatLng(lat, lng);

  /// "Building · Floor · Room", skipping empty parts.
  String get placeLine => [building, floor, room]
      .whereType<String>()
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .join(' · ');

  factory CampusLocation.fromMap(String id, Map<dynamic, dynamic> map) =>
      CampusLocation(
        id: id,
        sectionId: _str(map['sectionId']),
        name: _str(map['name']),
        building: _str(map['building']),
        floor: _opt(map['floor']),
        room: _opt(map['room']),
        personName: _opt(map['personName']),
        description: _opt(map['description']),
        lat: _double(map['lat']),
        lng: _double(map['lng']),
        imageUrl: _opt(map['imageUrl']),
        updatedAt: _int(map['updatedAt']),
      );

  /// Empty optional fields are written as null, so `update()` clears them.
  Map<String, Object?> toMap() => {
        'sectionId': sectionId,
        'name': name.trim(),
        'building': building.trim(),
        'floor': _opt(floor),
        'room': _opt(room),
        'personName': _opt(personName),
        'description': _opt(description),
        'lat': lat,
        'lng': lng,
        'imageUrl': _opt(imageUrl),
        'updatedAt': updatedAt,
      };

  /// Pass `null` to an optional field to clear it; omit it to keep it.
  CampusLocation copyWith({
    String? id,
    String? sectionId,
    String? name,
    String? building,
    Object? floor = _unset,
    Object? room = _unset,
    Object? personName = _unset,
    Object? description = _unset,
    double? lat,
    double? lng,
    Object? imageUrl = _unset,
    int? updatedAt,
  }) =>
      CampusLocation(
        id: id ?? this.id,
        sectionId: sectionId ?? this.sectionId,
        name: name ?? this.name,
        building: building ?? this.building,
        floor: identical(floor, _unset) ? this.floor : floor as String?,
        room: identical(room, _unset) ? this.room : room as String?,
        personName: identical(personName, _unset)
            ? this.personName
            : personName as String?,
        description: identical(description, _unset)
            ? this.description
            : description as String?,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        imageUrl:
            identical(imageUrl, _unset) ? this.imageUrl : imageUrl as String?,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  @override
  bool operator ==(Object other) =>
      other is CampusLocation &&
      other.id == id &&
      other.sectionId == sectionId &&
      other.name == name &&
      other.building == building &&
      other.floor == floor &&
      other.room == room &&
      other.personName == personName &&
      other.description == description &&
      other.lat == lat &&
      other.lng == lng &&
      other.imageUrl == imageUrl &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, sectionId, name, building, floor, room,
      personName, description, lat, lng, imageUrl, updatedAt);

  @override
  String toString() => 'CampusLocation($id, $name)';
}

const _unset = Object();

String _str(Object? v) => v == null ? '' : v.toString().trim();

String? _opt(Object? v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}

double _double(Object? v) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);

int _int(Object? v) =>
    v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? 0 : 0);
