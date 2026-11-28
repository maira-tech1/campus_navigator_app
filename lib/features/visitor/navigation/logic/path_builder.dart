import 'package:campusnav/core/config/app_config.dart';
import 'package:campusnav/core/config/app_strings.dart';
import 'package:campusnav/core/geo/geo_utils.dart';
import 'package:campusnav/core/models/campus_location.dart';
import 'package:campusnav/core/models/campus_route.dart';
import 'package:latlong2/latlong.dart';

import 'direction_builder.dart';
import 'nav_models.dart';

/// The destination is appended when the route ends farther away than this.
const double appendDestMeters = 10;

/// Consecutive points closer than this are merged.
const double minPointGapMeters = 2;

/// Default start when no route exists: Main Gate, 180 m south of the centre.
final LatLng fallbackStart = GeoUtils.offset(AppConfig.campusCenter, 0, -180);

/// Builds the walking plan to [dest].
///
/// - Route + [StartMode.route]: the recorded waypoints (destination appended
///   when the last waypoint is more than 10 m from it).
/// - Route + [StartMode.gps]: from [gps] join the route at its nearest
///   waypoint and follow it from there.
/// - No route: a straight line from [gps] (GPS mode) or Main Gate,
///   flagged [NavPlan.isDirect].
NavPlan buildPlan({
  CampusRoute? route,
  required CampusLocation dest,
  required StartMode mode,
  LatLng? gps,
}) {
  final useGps = mode == StartMode.gps && gps != null;
  final hasRoute = route != null && route.waypoints.length >= 2;
  final points = <_Point>[];
  final String startName;

  if (hasRoute) {
    final wps = route.waypoints;
    if (useGps) {
      startName = AppStrings.myLocation;
      final k = _nearestIndex(gps, [for (final w in wps) w.point]);
      points.add(_Point(gps));
      for (final w in wps.sublist(k)) {
        points.add(_Point(w.point, w.note));
      }
    } else {
      startName = route.startName;
      for (final w in wps) {
        points.add(_Point(w.point, w.note));
      }
    }
    if (GeoUtils.distanceMeters(points.last.p, dest.point) > appendDestMeters) {
      points.add(_Point(dest.point));
    }
  } else {
    startName = useGps ? AppStrings.myLocation : AppStrings.mainGate;
    points
      ..add(_Point(useGps ? gps : fallbackStart))
      ..add(_Point(dest.point));
  }

  final cleaned = _dropClosePoints(points);
  final path = [for (final p in cleaned) p.p];
  final notes = <int, String>{
    for (var i = 0; i < cleaned.length; i++)
      if (cleaned[i].note != null) i: cleaned[i].note!,
  };

  return NavPlan(
    path: path,
    steps: buildSteps(path, notes, startName, dest),
    totalMeters: GeoUtils.polylineLength(path),
    isDirect: !hasRoute,
    startName: startName,
    destination: dest.point,
  );
}

int _nearestIndex(LatLng p, List<LatLng> pts) {
  var best = 0;
  var bestDist = double.infinity;
  for (var i = 0; i < pts.length; i++) {
    final d = GeoUtils.distanceMeters(p, pts[i]);
    if (d < bestDist) {
      bestDist = d;
      best = i;
    }
  }
  return best;
}

/// Drops points closer than 2 m to the previous kept point. The end point is
/// always kept (it replaces a too-close predecessor), and a dropped point's
/// note moves to the point that absorbed it. Always returns >= 2 points.
List<_Point> _dropClosePoints(List<_Point> input) {
  if (input.length < 2) return [...input, ...input];
  final out = <_Point>[input.first];
  for (var i = 1; i < input.length; i++) {
    final p = input[i];
    final isEnd = i == input.length - 1;
    final tooClose = GeoUtils.distanceMeters(out.last.p, p.p) < minPointGapMeters;
    if (!tooClose) {
      out.add(p);
    } else if (isEnd && out.length > 1) {
      final absorbed = out.removeLast();
      out.add(_Point(p.p, p.note ?? absorbed.note));
    } else if (out.last.note == null && p.note != null) {
      out[out.length - 1] = _Point(out.last.p, p.note);
    }
  }
  if (out.length < 2) out.add(_Point(input.last.p, input.last.note));
  return out;
}

class _Point {
  const _Point(this.p, [this.note]);
  final LatLng p;
  final String? note;
}
