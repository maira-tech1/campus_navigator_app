import 'package:latlong2/latlong.dart';

/// One point on a recorded route, with an optional instruction note.
class Waypoint {
  const Waypoint({required this.lat, required this.lng, this.note});

  final double lat;
  final double lng;
  final String? note;

  LatLng get point => LatLng(lat, lng);

  /// Waypoints are list items, so there is no id.
  factory Waypoint.fromMap(Map<dynamic, dynamic> map) {
    final note = map['note'];
    return Waypoint(
      lat: _double(map['lat']),
      lng: _double(map['lng']),
      note: note is String && note.trim().isNotEmpty ? note.trim() : null,
    );
  }

  factory Waypoint.fromLatLng(LatLng p, {String? note}) =>
      Waypoint(lat: p.latitude, lng: p.longitude, note: note);

  Map<String, Object?> toMap() {
    final n = note?.trim();
    return {
      'lat': lat,
      'lng': lng,
      if (n != null && n.isNotEmpty) 'note': n,
    };
  }

  /// Pass `note: null` to clear the note; omit it to keep it.
  Waypoint copyWith({double? lat, double? lng, Object? note = _unset}) =>
      Waypoint(
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        note: identical(note, _unset) ? this.note : note as String?,
      );

  @override
  bool operator ==(Object other) =>
      other is Waypoint &&
      other.lat == lat &&
      other.lng == lng &&
      other.note == note;

  @override
  int get hashCode => Object.hash(lat, lng, note);

  @override
  String toString() => 'Waypoint($lat, $lng${note == null ? '' : ', $note'})';
}

const _unset = Object();

double _double(Object? v) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);
