import 'dart:math';

import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

/// Pure geometry helpers for campus navigation.
abstract final class GeoUtils {
  static const double _earthRadius = 6371000;
  static const double _metersPerDegree = 111320;
  static const double _walkSpeed = AppConfig.walkingSpeedMps;

  static double _rad(double d) => d * pi / 180;

  /// Haversine distance in meters.
  static double distanceMeters(LatLng a, LatLng b) {
    final dLat = _rad(b.latitude - a.latitude);
    final dLng = _rad(b.longitude - a.longitude);
    final h = pow(sin(dLat / 2), 2) +
        cos(_rad(a.latitude)) * cos(_rad(b.latitude)) * pow(sin(dLng / 2), 2);
    return 2 * _earthRadius * asin(min(1.0, sqrt(h)));
  }

  /// Initial bearing from [a] to [b] in degrees, 0..360 (0 = north).
  static double bearingDegrees(LatLng a, LatLng b) {
    final lat1 = _rad(a.latitude);
    final lat2 = _rad(b.latitude);
    final dLng = _rad(b.longitude - a.longitude);
    final y = sin(dLng) * cos(lat2);
    final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLng);
    return (atan2(y, x) * 180 / pi + 360) % 360;
  }

  /// Turn angle from [inBearing] to [outBearing], -180..180 (positive = right).
  static double turnAngle(double inBearing, double outBearing) {
    var d = (outBearing - inBearing) % 360;
    if (d > 180) d -= 360;
    if (d <= -180) d += 360;
    return d;
  }

  /// Eight-point compass name for a bearing.
  static String compassName(double bearing) {
    const names = [
      'north',
      'north-east',
      'east',
      'south-east',
      'south',
      'south-west',
      'west',
      'north-west',
    ];
    final i = (((bearing % 360) + 360) % 360 / 45).round() % 8;
    return names[i];
  }

  /// Point displaced from [origin] by [eastM] and [northM] meters.
  static LatLng offset(LatLng origin, double eastM, double northM) {
    return LatLng(
      origin.latitude + northM / _metersPerDegree,
      origin.longitude +
          eastM / (_metersPerDegree * cos(_rad(origin.latitude))),
    );
  }

  /// Total length of a polyline in meters.
  static double polylineLength(List<LatLng> pts) {
    var total = 0.0;
    for (var i = 1; i < pts.length; i++) {
      total += distanceMeters(pts[i - 1], pts[i]);
    }
    return total;
  }

  /// Projects [p] onto the polyline; returns distance along it, perpendicular
  /// offset, the closest segment index and the snapped point.
  static ({
    double alongMeters,
    double offsetMeters,
    int segmentIndex,
    LatLng snapped
  }) projectOnPolyline(LatLng p, List<LatLng> pts) {
    if (pts.isEmpty) {
      return (alongMeters: 0, offsetMeters: 0, segmentIndex: 0, snapped: p);
    }
    if (pts.length == 1) {
      return (
        alongMeters: 0,
        offsetMeters: distanceMeters(p, pts.first),
        segmentIndex: 0,
        snapped: pts.first,
      );
    }
    final origin = pts.first;
    final cosLat = cos(_rad(origin.latitude));
    (double, double) xy(LatLng q) => (
          (q.longitude - origin.longitude) * cosLat * _metersPerDegree,
          (q.latitude - origin.latitude) * _metersPerDegree,
        );
    final (px, py) = xy(p);

    var bestDist = double.infinity;
    var bestIndex = 0;
    var bestT = 0.0;
    var bestAlong = 0.0;
    var bestSnapped = pts.first;
    var prevLen = 0.0;

    for (var i = 0; i < pts.length - 1; i++) {
      final (ax, ay) = xy(pts[i]);
      final (bx, by) = xy(pts[i + 1]);
      final dx = bx - ax;
      final dy = by - ay;
      final len2 = dx * dx + dy * dy;
      var t = len2 == 0 ? 0.0 : ((px - ax) * dx + (py - ay) * dy) / len2;
      t = t.clamp(0.0, 1.0);
      final cx = ax + t * dx;
      final cy = ay + t * dy;
      final dist = sqrt(pow(px - cx, 2) + pow(py - cy, 2));
      final segLen = distanceMeters(pts[i], pts[i + 1]);
      if (dist < bestDist) {
        bestDist = dist;
        bestIndex = i;
        bestT = t;
        bestAlong = prevLen + t * segLen;
        bestSnapped = LatLng(
          pts[i].latitude + t * (pts[i + 1].latitude - pts[i].latitude),
          pts[i].longitude + t * (pts[i + 1].longitude - pts[i].longitude),
        );
      }
      prevLen += segLen;
    }
    assert(bestT >= 0);
    return (
      alongMeters: bestAlong,
      offsetMeters: bestDist,
      segmentIndex: bestIndex,
      snapped: bestSnapped,
    );
  }

  /// Point at [meters] along the polyline, clamped to its ends.
  static LatLng pointAtDistance(List<LatLng> pts, double meters) {
    if (pts.isEmpty) return const LatLng(0, 0);
    if (pts.length == 1 || meters <= 0) return pts.first;
    var remaining = meters;
    for (var i = 0; i < pts.length - 1; i++) {
      final segLen = distanceMeters(pts[i], pts[i + 1]);
      if (remaining <= segLen && segLen > 0) {
        final t = remaining / segLen;
        return LatLng(
          pts[i].latitude + t * (pts[i + 1].latitude - pts[i].latitude),
          pts[i].longitude + t * (pts[i + 1].longitude - pts[i].longitude),
        );
      }
      remaining -= segLen;
    }
    return pts.last;
  }

  /// Formats meters as '85 m' or '1.2 km'.
  static String formatDistance(double m) {
    if (m < 1000) return '${m.round()} m';
    return '${(m / 1000).toStringAsFixed(1)} km';
  }

  /// Walking ETA at [AppConfig.walkingSpeedMps].
  static String formatEta(double m) {
    final seconds = m / _walkSpeed;
    if (seconds < 60) return '< 1 min walk';
    return '${(seconds / 60).round()} min walk';
  }
}
