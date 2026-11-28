import 'package:campusnav/core/geo/geo_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  const origin = LatLng(33.0, 73.0);

  test('distance of 100 m north offset', () {
    final p = GeoUtils.offset(origin, 0, 100);
    expect(GeoUtils.distanceMeters(origin, p), closeTo(100, 1));
  });

  test('bearings', () {
    expect(GeoUtils.bearingDegrees(origin, GeoUtils.offset(origin, 0, 100)),
        closeTo(0, 0.5));
    expect(GeoUtils.bearingDegrees(origin, GeoUtils.offset(origin, 100, 0)),
        closeTo(90, 0.5));
  });

  test('turnAngle', () {
    expect(GeoUtils.turnAngle(350, 10), closeTo(20, 1e-9));
    expect(GeoUtils.turnAngle(10, 350), closeTo(-20, 1e-9));
    expect(GeoUtils.turnAngle(0, 270), closeTo(-90, 1e-9));
  });

  test('projectOnPolyline', () {
    final line = [origin, GeoUtils.offset(origin, 0, 200)];
    final p = GeoUtils.offset(origin, 10, 100);
    final r = GeoUtils.projectOnPolyline(p, line);
    expect(r.alongMeters, closeTo(100, 1));
    expect(r.offsetMeters, closeTo(10, 1));
    expect(r.segmentIndex, 0);
  });

  test('pointAtDistance midpoint', () {
    final end = GeoUtils.offset(origin, 0, 200);
    final mid = GeoUtils.pointAtDistance([origin, end], 100);
    expect(GeoUtils.distanceMeters(origin, mid), closeTo(100, 1));
    expect(GeoUtils.pointAtDistance([origin, end], 999), end);
  });

  test('formatting', () {
    expect(GeoUtils.formatDistance(85), '85 m');
    expect(GeoUtils.formatDistance(1234), '1.2 km');
    expect(GeoUtils.formatEta(30), '< 1 min walk');
    expect(GeoUtils.compassName(45), 'north-east');
  });
}
