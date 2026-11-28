import 'package:campusnav/core/config/app_strings.dart';
import 'package:campusnav/core/geo/geo_utils.dart';
import 'package:campusnav/core/models/campus_location.dart';
import 'package:latlong2/latlong.dart';

import 'nav_models.dart';

/// Turns smaller than this (degrees) are treated as going straight on.
const double straightMaxDegrees = 30;

/// Turns larger than this (degrees) are treated as turning around.
const double turnMaxDegrees = 150;

/// Builds turn-by-turn steps for [path].
///
/// [notesByIndex] maps a path vertex index to the admin's waypoint note.
/// Interior vertices become a step when the walker turns (30..150 degrees:
/// left/right, more than 150: turn around) or when the vertex carries a note
/// (the note replaces the instruction, the turn is kept for the icon).
/// Gentle bends merge into the current straight leg.
List<DirectionStep> buildSteps(
  List<LatLng> path,
  Map<int, String> notesByIndex,
  String startName,
  CampusLocation dest,
) {
  if (path.isEmpty) return const [];
  final last = path.length - 1;

  // Cumulative metres to every vertex.
  final cumulative = List<double>.filled(path.length, 0);
  for (var i = 1; i < path.length; i++) {
    cumulative[i] =
        cumulative[i - 1] + GeoUtils.distanceMeters(path[i - 1], path[i]);
  }

  final arriveNote = notesByIndex[last];
  final arrive = _Draft(
    kind: StepKind.arrive,
    instruction: AppStrings.arriveAt(dest.name),
    detail: arriveNote ?? _orNull(dest.placeLine),
    index: last,
  );
  if (path.length < 2) return [arrive.build(path, cumulative, null)];

  final drafts = <_Draft>[
    _Draft(
      kind: StepKind.depart,
      instruction: AppStrings.headFrom(
        GeoUtils.compassName(GeoUtils.bearingDegrees(path[0], path[1])),
        startName,
      ),
      detail: notesByIndex[0],
      index: 0,
    ),
  ];

  for (var i = 1; i < last; i++) {
    final angle = GeoUtils.turnAngle(
      GeoUtils.bearingDegrees(path[i - 1], path[i]),
      GeoUtils.bearingDegrees(path[i], path[i + 1]),
    );
    final turn = turnKindFor(angle);
    final note = notesByIndex[i];
    if (note != null) {
      drafts.add(_Draft(kind: StepKind.note, instruction: note, turn: turn, index: i));
    } else if (turn != null) {
      drafts.add(_Draft(kind: turn, instruction: _turnText(turn), index: i));
    }
  }
  drafts.add(arrive);

  return [
    for (var s = 0; s < drafts.length; s++)
      drafts[s].build(
        path,
        cumulative,
        s + 1 < drafts.length ? cumulative[drafts[s + 1].index] : null,
      ),
  ];
}

/// Classifies a signed turn angle (positive = right) into a step kind,
/// or null when the walker keeps going straight.
StepKind? turnKindFor(double angle) {
  final a = angle.abs();
  if (a < straightMaxDegrees) return null;
  if (a > turnMaxDegrees) return StepKind.uTurn;
  return angle > 0 ? StepKind.right : StepKind.left;
}

String _turnText(StepKind kind) => switch (kind) {
      StepKind.left => AppStrings.turnLeft,
      StepKind.right => AppStrings.turnRight,
      _ => AppStrings.turnAround,
    };

String? _orNull(String s) => s.isEmpty ? null : s;

class _Draft {
  const _Draft({
    required this.kind,
    required this.instruction,
    required this.index,
    this.detail,
    this.turn,
  });

  final StepKind kind;
  final String instruction;
  final String? detail;
  final StepKind? turn;
  final int index;

  DirectionStep build(List<LatLng> path, List<double> cumulative, double? nextAlong) {
    final start = cumulative[index];
    return DirectionStep(
      kind: kind,
      instruction: instruction,
      detail: detail,
      turn: turn,
      startAlong: start,
      length: nextAlong == null ? 0 : nextAlong - start,
      at: path[index],
    );
  }
}
