import 'package:latlong2/latlong.dart';

/// Where the walk starts: the route's provided start point or the phone's GPS.
enum StartMode {
  route,
  gps;

  static StartMode fromQuery(String? v) => v == 'gps' ? gps : route;

  /// Value used in the `start=` query parameter.
  String get query => name;
}

enum StepKind { depart, straight, left, right, uTurn, note, arrive }

/// One turn-by-turn instruction placed on the path.
class DirectionStep {
  const DirectionStep({
    required this.kind,
    required this.instruction,
    required this.startAlong,
    required this.length,
    required this.at,
    this.detail,
    this.turn,
  });

  final StepKind kind;
  final String instruction;

  /// Optional second line (destination place line or arrival note).
  final String? detail;

  /// For [StepKind.note] steps placed on a corner: the turn made there
  /// ([StepKind.left], [StepKind.right] or [StepKind.uTurn]); otherwise null.
  final StepKind? turn;

  /// Metres along the path where this step begins.
  final double startAlong;

  /// Metres from this step to the next one (0 for the arrive step).
  final double length;

  /// Vertex the step is attached to.
  final LatLng at;

  /// The step kind that decides the icon (a note on a corner shows the turn).
  StepKind get iconKind => kind == StepKind.note ? (turn ?? StepKind.note) : kind;

  @override
  String toString() =>
      'DirectionStep($kind, "$instruction", @${startAlong.toStringAsFixed(1)} m)';
}

/// Everything needed to draw and follow one walk.
class NavPlan {
  const NavPlan({
    required this.path,
    required this.steps,
    required this.totalMeters,
    required this.isDirect,
    required this.startName,
    required this.destination,
  });

  /// At least two points, start first, destination last.
  final List<LatLng> path;
  final List<DirectionStep> steps;
  final double totalMeters;

  /// True when no recorded route exists and the path is a straight line.
  final bool isDirect;
  final String startName;

  /// The location's own coordinate (used for the arrival check).
  final LatLng destination;
}

/// Where the user is relative to a [NavPlan].
class NavProgress {
  const NavProgress({
    required this.along,
    required this.remaining,
    required this.activeStep,
    required this.displayStep,
    required this.toNext,
    required this.arrived,
    required this.snapped,
    required this.segmentIndex,
    this.heading,
  });

  /// Metres walked along the path (projection of the user onto it).
  final double along;

  /// Metres left to the destination along the path.
  final double remaining;

  /// Index of the step currently being followed.
  final int activeStep;

  /// Index of the step to show on the step card: the depart step right after
  /// starting, otherwise the next manoeuvre ahead.
  final int displayStep;

  /// Metres from the user to the start of the step after [activeStep]
  /// (or to the destination on the last leg).
  final double toNext;

  final bool arrived;

  /// The user's position snapped onto the path.
  final LatLng snapped;

  /// Index of the path segment the user is on.
  final int segmentIndex;

  /// Bearing of the current path segment in degrees, null if undefined.
  final double? heading;

  /// 0..1 share of the path already walked.
  double get fraction {
    final total = along + remaining;
    return total <= 0 ? 1 : (along / total).clamp(0.0, 1.0);
  }
}
