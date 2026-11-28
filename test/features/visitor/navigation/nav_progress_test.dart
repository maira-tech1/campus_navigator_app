import 'package:campusnav/core/config/app_config.dart';
import 'package:campusnav/core/geo/geo_utils.dart';
import 'package:campusnav/core/models/campus_location.dart';
import 'package:campusnav/features/visitor/navigation/logic/direction_builder.dart';
import 'package:campusnav/features/visitor/navigation/logic/nav_models.dart';
import 'package:campusnav/features/visitor/navigation/logic/nav_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

LatLng at(double e, double n) => GeoUtils.offset(AppConfig.campusCenter, e, n);

NavPlan lPlan() {
  final path = [at(0, 0), at(0, 100), at(100, 100)];
  final dest = CampusLocation(
    id: 'l1',
    sectionId: 's1',
    name: 'Lab',
    building: 'Block C',
    lat: path.last.latitude,
    lng: path.last.longitude,
  );
  return NavPlan(
    path: path,
    steps: buildSteps(path, const {}, 'Main Gate', dest),
    totalMeters: GeoUtils.polylineLength(path),
    isDirect: false,
    startName: 'Main Gate',
    destination: dest.point,
  );
}

void main() {
  test('user halfway along gets the right remaining distance', () {
    final plan = lPlan();
    final p = computeProgress(plan, at(0, 100));
    expect(plan.totalMeters, closeTo(200, 2));
    expect(p.along, closeTo(100, 1));
    expect(p.remaining, closeTo(100, 1));
    expect(p.fraction, closeTo(0.5, 0.01));
    expect(p.arrived, isFalse);
  });

  test('a point beside the path is projected onto it', () {
    final p = computeProgress(lPlan(), at(4, 40));
    expect(p.along, closeTo(40, 1));
    expect(p.activeStep, 0);
    expect(p.displayStep, 1, reason: 'after the first metres the card shows the turn ahead');
    expect(p.toNext, closeTo(60, 1));
    expect(p.heading, closeTo(0, 1));
  });

  test('the depart step stays on the card right after starting', () {
    final p = computeProgress(lPlan(), at(0, 2));
    expect(p.activeStep, 0);
    expect(p.displayStep, 0);
  });

  test('a step becomes active 3 m before its vertex', () {
    final p = computeProgress(lPlan(), at(0, 98));
    expect(p.activeStep, 1);
    expect(p.displayStep, 2);
  });

  test('on the second leg the heading is east', () {
    final p = computeProgress(lPlan(), at(50, 100));
    expect(p.heading, closeTo(90, 1));
    expect(p.remaining, closeTo(50, 1));
  });

  test('arrives within the arrival radius of the destination', () {
    final p = computeProgress(lPlan(), at(90, 100));
    expect(p.arrived, isTrue);
  });
}
