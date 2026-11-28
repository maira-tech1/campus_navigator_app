import 'package:campusnav/core/config/app_config.dart';
import 'package:campusnav/core/data/seed_data.dart';
import 'package:campusnav/core/geo/geo_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

// OSM bounding box of the COMSATS Wah campus (way 235671345).
const _south = 33.7418566, _north = 33.7470286;
const _west = 72.7849283, _east = 72.7882435;

bool _inCampus(num lat, num lng) =>
    lat >= _south && lat <= _north && lng >= _west && lng <= _east;

void main() {
  var n = 0;
  final update = buildSeedUpdate(() => 'k${n++}');
  Iterable<MapEntry<String, Object?>> under(String p) =>
      update.entries.where((e) => e.key.startsWith('$p/'));

  test('5 sections, 10 locations, 6 routes', () {
    expect(under('sections').length, 5);
    expect(under('locations').length, 10);
    expect(under('routes').length, 6);
  });

  test('every location and waypoint is inside the campus', () {
    for (final e in under('locations')) {
      final m = e.value as Map;
      expect(_inCampus(m['lat'] as num, m['lng'] as num), isTrue,
          reason: m['name'] as String);
    }
    for (final e in under('routes')) {
      for (final w in (e.value as Map)['waypoints'] as List) {
        expect(_inCampus(w['lat'] as num, w['lng'] as num), isTrue,
            reason: e.key);
      }
    }
  });

  test('routes start at Main Gate and end at their location', () {
    for (final e in under('routes')) {
      final lid = e.key.split('/')[1];
      final loc = update['locations/$lid'] as Map;
      final pts = ((e.value as Map)['waypoints'] as List)
          .map((w) => LatLng((w['lat'] as num).toDouble(), (w['lng'] as num).toDouble()))
          .toList();
      expect(GeoUtils.distanceMeters(pts.first, AppConfig.mainGate), lessThan(2));
      final dest = LatLng((loc['lat'] as num).toDouble(), (loc['lng'] as num).toDouble());
      expect(GeoUtils.distanceMeters(pts.last, dest), lessThan(1));
    }
  });
}
