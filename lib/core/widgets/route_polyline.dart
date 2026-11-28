import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

/// Route line for a `PolylineLayer`: width 6, primary, 2 px white casing.
/// [traveled] draws the already-walked part in the outline colour.
///
/// Pass [context] to follow the theme (dark primary/outline); without it the
/// light tokens are used.
Polyline routePolyline(
  List<LatLng> points, {
  bool traveled = false,
  BuildContext? context,
}) {
  final scheme = context == null ? null : Theme.of(context).colorScheme;
  final color = traveled
      ? (scheme?.outline ?? WfColors.outline)
      : (scheme?.primary ?? WfColors.primary);
  return Polyline(
    points: points,
    strokeWidth: 6,
    color: color,
    borderStrokeWidth: 2,
    borderColor: Colors.white,
    strokeCap: StrokeCap.round,
    strokeJoin: StrokeJoin.round,
  );
}
