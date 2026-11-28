import 'package:campusnav/core/core.dart';
import 'package:campusnav/features/admin/locations/admin_locations_screen.dart';
import 'package:campusnav/features/admin/locations/location_form_screen.dart';
import 'package:campusnav/features/admin/locations/map_picker_screen.dart';
import 'package:campusnav/features/admin/routes/route_editor_screen.dart';
import 'package:campusnav/features/admin/sections/admin_sections_screen.dart';
import 'package:campusnav/features/admin/sections/section_editor_sheet.dart';
import 'package:campusnav/features/admin/visitors/visitor_log_screen.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// 360x690 dp at text scale 1.3, light + dark, online + offline (CONTRACT 9.8).

String _long(String s, int n) => (s * n).substring(0, n);

final _sections = [
  const Section(
      id: 's1',
      name: 'Department of Electrical and Computer En',
      iconKey: 'lecture'),
  const Section(id: 's2', name: 'Library', iconKey: 'library', order: 1),
  const Section(id: 's3', name: 'Laboratories', iconKey: 'lab', order: 2),
];

final _location = CampusLocation(
  id: 'l1',
  sectionId: 's1',
  name: 'Professor Muhammad Abdullah Al-Rahman Memorial Hall',
  building: 'Faculty of Engineering and Applied Sciences Block',
  floor: 'Second floor, east wing',
  room: 'Room 204-B (north corridor)',
  personName: 'Dr. Muhammad Abdullah Al-Rahman Khan Niazi',
  description: _long('Long description text. ', 200),
  lat: 31.5,
  lng: 74.3,
);

final _locations = [
  _location,
  _location.copyWith(id: 'l2', name: 'Short'),
  _location.copyWith(id: 'l3', sectionId: 's2'),
];

final _routes = {
  'l1': const CampusRoute(
    locationId: 'l1',
    startName: 'Main gate of the university campus, left side',
    waypoints: [
      Waypoint(lat: 31.49, lng: 74.29, note: 'Walk straight'),
      Waypoint(lat: 31.495, lng: 74.295),
      Waypoint(lat: 31.5, lng: 74.3),
    ],
  ),
};

final _visits = [
  for (var i = 0; i < 12; i++)
    Visit(
      id: 'v$i',
      name: i == 0
          ? 'Abdulrahman Muhammad Hassan Raza Al-Farooqui Sr'
          : 'Visitor number $i with a rather long name',
      at: DateTime.now().subtract(Duration(hours: i * 20)),
      navigations: [
        for (var n = 0; n < 5; n++)
          VisitNavigation(
            locationId: 'l1',
            locationName: _location.name,
            at: DateTime.now().subtract(Duration(hours: i * 20, minutes: n)),
          ),
      ],
    ),
];

List<Override> _overrides({
  required bool online,
  List<Section>? sections,
  List<Visit>? visits,
  bool loading = false,
}) {
  Stream<T> s<T>(T v) => loading ? const Stream.empty() : Stream.value(v);
  return [
    sectionsProvider.overrideWith((ref) => s(sections ?? _sections)),
    locationsProvider.overrideWith((ref) => s(_locations)),
    routesProvider.overrideWith((ref) => s(_routes)),
    visitsProvider.overrideWith((ref) => s(visits ?? _visits)),
    connectedProvider.overrideWith((ref) => Stream.value(online)),
  ];
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void _layoutTest(
  String name,
  Widget Function() screen, {
  bool onlineOnly = false,
  List<Override> Function(bool online)? overrides,
  Future<void> Function(WidgetTester tester)? after,
}) {
  for (final dark in [false, true]) {
    for (final online in [true, false]) {
      if (onlineOnly && !online) continue;
      testWidgets(
          '$name ${dark ? "dark" : "light"} ${online ? "online" : "offline"}',
          (tester) async {
        final overflows = <String>[];
        final prev = FlutterError.onError;
        FlutterError.onError = (d) {
          if (d.exceptionAsString().contains('overflowed')) {
            overflows.add(d.exceptionAsString().split('\n').first);
          }
        };
        addTearDown(() => FlutterError.onError = prev);

        tester.view.physicalSize = const Size(360 * 3, 690 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(ProviderScope(
          overrides: overrides?.call(online) ?? _overrides(online: online),
          child: MaterialApp(
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: screen(),
          ),
        ));
        await _settle(tester);
        if (after != null) await after(tester);

        FlutterError.onError = prev;
        // Drain non-layout errors (map tile HTTP 400 etc.).
        tester.takeException();
        expect(overflows, isEmpty);
      });
    }
  }
}

void main() {
  _layoutTest('sections data', () => const AdminSectionsScreen());
  _layoutTest('sections empty', () => const AdminSectionsScreen(),
      overrides: (o) => _overrides(online: o, sections: []));
  _layoutTest('sections loading', () => const AdminSectionsScreen(),
      overrides: (o) => _overrides(online: o, loading: true));

  _layoutTest(
      'locations data', () => const AdminLocationsScreen(sectionId: 's1'));
  _layoutTest(
      'locations empty', () => const AdminLocationsScreen(sectionId: 's3'));

  _layoutTest('location form create', () => const LocationFormScreen());
  _layoutTest(
      'location form edit', () => const LocationFormScreen(locationId: 'l1'));

  _layoutTest('visitor log data', () => const VisitorLogScreen());
  _layoutTest('visitor log empty', () => const VisitorLogScreen(),
      overrides: (o) => _overrides(online: o, visits: const []));

  for (final edit in [false, true]) {
    _layoutTest(
      'section editor sheet ${edit ? "rename" : "new"}',
      () => Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showSectionEditorSheet(context,
                  section: edit ? _sections.first : null),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      onlineOnly: true,
      after: (tester) async {
        await tester.tap(find.text('open'));
        await _settle(tester);
      },
    );
  }

  // Map screens: tile fetches fail in tests (HTTP 400); only overflow counts.
  _layoutTest('map picker', () => const MapPickerScreen());
  _layoutTest('route editor', () => const RouteEditorScreen(locationId: 'l1'));
  _layoutTest(
      'route editor no route', () => const RouteEditorScreen(locationId: 'l2'));
}
