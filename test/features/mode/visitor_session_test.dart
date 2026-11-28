import 'package:campusnav/core/models/campus_location.dart';
import 'package:campusnav/features/mode/visitor_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Admin "Switch to visitor mode" opens /visitor without the name step.
  test('no session: logging navigation is a silent no-op', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(visitorSessionProvider), isNull);
    const loc = CampusLocation(
      id: 'l1',
      sectionId: 's1',
      name: 'Room A-101',
      building: 'Academic Block A',
      lat: 0,
      lng: 0,
    );
    // Must not touch Firebase or shared_preferences (neither is set up here).
    expect(
      () => container.read(visitorSessionProvider.notifier).logNavigation(loc),
      returnsNormally,
    );
    expect(container.read(visitorSessionProvider), isNull);
  });
}
