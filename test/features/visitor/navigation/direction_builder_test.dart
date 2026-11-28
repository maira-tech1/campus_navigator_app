import 'package:campusnav/core/config/app_config.dart';
import 'package:campusnav/core/geo/geo_utils.dart';
import 'package:campusnav/core/models/campus_location.dart';
import 'package:campusnav/core/models/campus_route.dart';
import 'package:campusnav/core/models/waypoint.dart';
import 'package:campusnav/features/visitor/navigation/logic/direction_builder.dart';
import 'package:campusnav/features/visitor/navigation/logic/nav_models.dart';
import 'package:campusnav/features/visitor/navigation/logic/path_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

LatLng at(double e, double n) => GeoUtils.offset(AppConfig.campusCenter, e, n);

CampusLocation dest(LatLng p) => CampusLocation(
      id: 'l1',
      sectionId: 's1',
      name: 'Room A-101',
      building: 'Academic Block A',
      floor: 'Ground',
      room: 'A-101',
      lat: p.latitude,
      lng: p.longitude,
    );

void main() {
  group('buildSteps', () {
    test('L-shaped path north then east gives depart, right turn, arrive', () {
      final path = [at(0, 0), at(0, 100), at(80, 100)];
      final steps = buildSteps(path, const {}, 'Main Gate', dest(path.last));

      expect(steps.map((s) => s.kind), [StepKind.depart, StepKind.right, StepKind.arrive]);
      expect(steps[0].instruction, 'Head north from Main Gate');
      expect(steps[1].instruction, 'Turn right');
      expect(steps[2].instruction, 'Arrive at Room A-101');
      expect(steps[2].detail, 'Academic Block A · Ground · A-101');

      expect(steps[0].startAlong, 0);
      expect(steps[1].startAlong, closeTo(100, 1));
      expect(steps[2].startAlong, closeTo(180, 1.5));
      expect(steps[0].length, closeTo(100, 1));
      expect(steps[1].length, closeTo(80, 1));
      expect(steps[2].length, 0);
    });

    test('north then west is a left turn', () {
      final path = [at(0, 0), at(0, 60), at(-60, 60)];
      final steps = buildSteps(path, const {}, 'Main Gate', dest(path.last));
      expect(steps[1].kind, StepKind.left);
      expect(steps[1].instruction, 'Turn left');
    });

    test('gentle bends merge into the straight leg', () {
      final path = [at(0, 0), at(0, 50), at(10, 100), at(10, 150)];
      final steps = buildSteps(path, const {}, 'Main Gate', dest(path.last));
      expect(steps.map((s) => s.kind), [StepKind.depart, StepKind.arrive]);
      expect(steps[0].length, closeTo(steps[1].startAlong, 0.01));
    });

    test('doubling back is a turn around', () {
      final path = [at(0, 0), at(0, 50), at(2, 0)];
      final steps = buildSteps(path, const {}, 'Main Gate', dest(path.last));
      expect(steps[1].kind, StepKind.uTurn);
      expect(steps[1].instruction, 'Turn around');
    });

    test('a waypoint note replaces the instruction and keeps the turn icon', () {
      final path = [at(0, 0), at(0, 60), at(-60, 60)];
      final steps = buildSteps(
        path,
        const {1: 'Turn left at the fountain'},
        'Main Gate',
        dest(path.last),
      );
      expect(steps[1].kind, StepKind.note);
      expect(steps[1].instruction, 'Turn left at the fountain');
      expect(steps[1].turn, StepKind.left);
      expect(steps[1].iconKind, StepKind.left);
    });

    test('a note on the destination becomes the arrive detail', () {
      final path = [at(0, 0), at(0, 60)];
      final steps = buildSteps(path, const {1: 'Take the stairs'}, 'Main Gate', dest(path.last));
      expect(steps.last.kind, StepKind.arrive);
      expect(steps.last.detail, 'Take the stairs');
    });
  });

  group('buildPlan', () {
    final route = CampusRoute(
      locationId: 'l1',
      waypoints: [
        Waypoint.fromLatLng(at(0, -180)),
        Waypoint.fromLatLng(at(0, -60)),
        Waypoint.fromLatLng(at(-60, -60), note: 'Turn left at the fountain'),
      ],
    );
    final d = dest(at(-60, 40));

    test('route start uses waypoints and appends a far destination', () {
      final plan = buildPlan(route: route, dest: d, mode: StartMode.route);
      expect(plan.path.length, 4);
      expect(plan.isDirect, isFalse);
      expect(plan.startName, AppConfig.defaultStartName);
      expect(plan.steps.map((s) => s.kind), [StepKind.depart, StepKind.left, StepKind.note, StepKind.arrive]);
      expect(plan.totalMeters, closeTo(120 + 60 + 100, 2));
    });

    test('GPS start joins the route at the nearest waypoint', () {
      final plan = buildPlan(route: route, dest: d, mode: StartMode.gps, gps: at(5, -70));
      expect(plan.path.first, at(5, -70));
      expect(GeoUtils.distanceMeters(plan.path[1], at(0, -60)), lessThan(0.5));
      expect(plan.path.length, 4);
    });

    test('no route gives a direct path from Main Gate', () {
      final plan = buildPlan(dest: d, mode: StartMode.route);
      expect(plan.isDirect, isTrue);
      expect(plan.path.length, 2);
      expect(GeoUtils.distanceMeters(plan.path.first, AppConfig.mainGate), lessThan(0.5));
      expect(plan.steps.first.kind, StepKind.depart);
      expect(plan.steps.last.kind, StepKind.arrive);
    });

    test('points closer than 2 m are dropped', () {
      final noisy = CampusRoute(
        locationId: 'l1',
        waypoints: [
          Waypoint.fromLatLng(at(0, 0)),
          Waypoint.fromLatLng(at(0, 1)),
          Waypoint.fromLatLng(at(0, 50)),
        ],
      );
      final plan = buildPlan(route: noisy, dest: dest(at(0, 50)), mode: StartMode.route);
      expect(plan.path.length, 2);
    });
  });
}
