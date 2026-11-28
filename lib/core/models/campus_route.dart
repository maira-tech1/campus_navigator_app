import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import 'waypoint.dart';

/// A recorded walking route to one location. Stored at `/routes/{locationId}`.
class CampusRoute {
  const CampusRoute({
    required this.locationId,
    this.startName = AppConfig.defaultStartName,
    this.source = sourceManual,
    required this.waypoints,
    this.updatedAt = 0,
  });

  static const sourceManual = 'manual';
  static const sourceGps = 'gps';

  final String locationId;
  final String startName;

  /// [sourceManual] or [sourceGps].
  final String source;

  /// At least 2 points: start first, destination last.
  final List<Waypoint> waypoints;

  /// Milliseconds since epoch.
  final int updatedAt;

  LatLng get start =>
      waypoints.isEmpty ? AppConfig.campusCenter : waypoints.first.point;

  List<LatLng> get points => [for (final w in waypoints) w.point];

  factory CampusRoute.fromMap(String locationId, Map<dynamic, dynamic> map) {
    final start = map['startName'];
    final updated = map['updatedAt'];
    return CampusRoute(
      locationId: locationId,
      startName: start is String && start.trim().isNotEmpty
          ? start.trim()
          : AppConfig.defaultStartName,
      source: map['source'] == sourceGps ? sourceGps : sourceManual,
      waypoints: _waypoints(map['waypoints']),
      updatedAt: updated is num ? updated.toInt() : 0,
    );
  }

  Map<String, Object?> toMap() => {
        'startName': startName,
        'source': source,
        'waypoints': [for (final w in waypoints) w.toMap()],
        'updatedAt': updatedAt,
      };

  CampusRoute copyWith({
    String? locationId,
    String? startName,
    String? source,
    List<Waypoint>? waypoints,
    int? updatedAt,
  }) =>
      CampusRoute(
        locationId: locationId ?? this.locationId,
        startName: startName ?? this.startName,
        source: source ?? this.source,
        waypoints: waypoints ?? this.waypoints,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  @override
  String toString() =>
      'CampusRoute($locationId, ${waypoints.length} waypoints)';
}

/// Realtime Database may return arrays as a List (possibly with null holes)
/// or as a Map keyed "0", "1", ...
List<Waypoint> _waypoints(Object? raw) {
  final Iterable<Object?> items;
  if (raw is List) {
    items = raw;
  } else if (raw is Map) {
    final keys = raw.keys.toList()
      ..sort((a, b) {
        final ia = int.tryParse(a.toString());
        final ib = int.tryParse(b.toString());
        if (ia != null && ib != null) return ia.compareTo(ib);
        return a.toString().compareTo(b.toString());
      });
    items = keys.map((k) => raw[k]);
  } else {
    return const [];
  }
  return [
    for (final item in items)
      if (item is Map && item['lat'] is num && item['lng'] is num)
        Waypoint.fromMap(item),
  ];
}
