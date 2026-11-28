import 'package:campusnav/core/config/app_config.dart';
import 'package:campusnav/core/geo/geo_utils.dart';
import 'package:latlong2/latlong.dart';

import 'nav_models.dart';

/// A step counts as reached this many metres before its vertex.
const double stepLeadMeters = 3;

/// Arrived when this little of the path is left.
const double arriveRemainingMeters = 5;

/// The depart step stays on the card for the first metres of the walk.
const double departShowMeters = 8;

/// Projects [user] onto the plan's path and derives the walking progress.
NavProgress computeProgress(NavPlan plan, LatLng user) {
  final path = plan.path;
  final steps = plan.steps;
  final proj = GeoUtils.projectOnPolyline(user, path);
  final total = plan.totalMeters;
  final along = proj.alongMeters.clamp(0.0, total);
  final remaining = (total - along).clamp(0.0, total);

  var active = 0;
  for (var i = 0; i < steps.length; i++) {
    if (steps[i].startAlong <= along + stepLeadMeters) active = i;
  }
  final hasNext = active + 1 < steps.length;
  final toNext = hasNext
      ? (steps[active + 1].startAlong - along).clamp(0.0, total)
      : remaining;
  final display = steps.isEmpty
      ? 0
      : (active == 0 && along < departShowMeters) || !hasNext
          ? active
          : active + 1;

  final seg = proj.segmentIndex;
  double? heading;
  if (seg + 1 < path.length && GeoUtils.distanceMeters(path[seg], path[seg + 1]) > 0) {
    heading = GeoUtils.bearingDegrees(path[seg], path[seg + 1]);
  }

  final arrived = GeoUtils.distanceMeters(user, plan.destination) <= AppConfig.arrivalMeters ||
      remaining <= arriveRemainingMeters;

  return NavProgress(
    along: along,
    remaining: remaining,
    activeStep: active,
    displayStep: display,
    toNext: toNext,
    arrived: arrived,
    snapped: proj.snapped,
    segmentIndex: seg,
    heading: heading,
  );
}
