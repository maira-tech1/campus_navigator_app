# Member B: Visitor mode + app shell prompt (single app, two modes) (paste into your AI coding tool)

Paste everything below the line into Claude Code / Cursor at the repo root.
Paste Phase 0 first. Paste Phase 1 only after the 25-minute checkpoint.

---

## ROLE AND CONTEXT

You are a senior Flutter engineer building the **Visitor mode** (plus the app shell, mode select
screen and design system) of "Campus Navigator" for a 2-hour university competition
(VisioSpark 2026, COMSATS Wah). It is ONE Flutter app with two modes (Admin and Visitor) chosen
on a launch screen. A second developer builds Admin mode in parallel in the same app. Both modes
share `lib/core`. You work only in the folders the contract gives to Member B.

**Before writing any code, read `docs/CONTRACT.md` completely.** It defines the architecture,
Realtime Database schema, shared providers, design system tokens, shared widgets, wording and
file ownership. Follow it exactly. If something in this prompt conflicts with the contract, the
contract wins. Ask me before changing anything the contract marks as owned by Member A.

If these skills are available, use them: `ui-ux-pro-max` (stack: flutter) for UI decisions,
`anti-ui-slop` finish gate before you report a screen done, `animate` principles (translated to
Flutter, motion only where contract 9.7 allows). Do not use web-only guidance (HTML/CSS) for Flutter.

Hard rules:
- Flutter stable, Material 3, Riverpod v3 with hand-written providers, go_router. No codegen.
- Visitor mode needs no login and never writes campus data. Its ONLY writes are the visit log
  (`logVisit`, `logNavigation` through the repository), and a failed log write must never block
  or slow the user (fire and forget, catch and ignore).
- Use ONLY tokens, theme, strings and widgets from `lib/core`. No raw hex colours, no raw font
  sizes, no new icon packages, no emoji.
- All navigation maths lives in pure Dart files (no Flutter imports) so it is testable and explainable.
- Every list: loading skeleton, error with retry, empty state. Every screen: `SafeArea`, no overflow
  at 360 dp width and text scale 1.3.
- One screen per file, private widget classes instead of helper methods, `ValueKey(id)` on list items.
- After each task, run `flutter analyze` and fix all errors before moving on.

---

## PHASE 0 (minutes 0-25): app scaffold, mode shell and design system

You own: `lib/main.dart`, `lib/app.dart`, `lib/router/app_router.dart`, `lib/features/mode/`,
`lib/core/design/`, `lib/core/widgets/`, `lib/core/geo/`, and later `lib/features/visitor/`.

1. **Scaffold (first 5 minutes, then push immediately so Member A can run flutterfire):**
   ```bash
   flutter create --org pk.edu.cui.campusnav --project-name campusnav --platforms android campus_navigator
   cd campus_navigator && git init
   flutter pub add flutter_riverpod go_router firebase_core firebase_auth firebase_database flutter_map latlong2 geolocator image_picker http cached_network_image google_fonts shared_preferences
   ```
   Set `applicationId = "pk.edu.cui.campusnav"`, `minSdk = 23`, `android:label="Campus Navigator"`,
   and the 3 permissions in the MAIN manifest (contract section 5).
   Create the full folder tree from contract section 4 with stub files:
   `admin_routes.dart` containing `final List<RouteBase> adminRoutes = [];` and
   `visitor_routes.dart` containing `final List<RouteBase> visitorRoutes = [];`.
   Copy `CONTRACT.md` into `docs/`. Push.
2. `lib/main.dart` per contract 8.2 (Firebase init, persistence ON, `ProviderScope`).
   `lib/app.dart`: `MaterialApp.router` with `AppTheme.light()`, `AppTheme.dark()`,
   `ThemeMode.system`, router from `appRouterProvider`.
3. `lib/router/app_router.dart` exactly as contract 8.3 (uses Member A's `isAdminProvider` and
   `authRefreshListenableProvider`; if not pushed yet, write against those names).
4. `lib/features/mode/mode_select_screen.dart` (the Welcome screen) per contract section 4 "Modes"
   and the motion row in 9.7:
   - Top 40% of the screen: `RouteIntroIllustration`, a `CustomPainter` showing a soft surfaceMuted
     rounded panel with 3-4 faint block shapes (buildings) and a dashed primary route line that
     DRAWS from a green start dot to an amber destination pin (`PathMetric.extractPath` driven by
     an `AnimationController`, 900 ms, `Curves.easeInOutCubic`). Pure shapes, no images, no Lottie.
   - Then: wordmark (`Icons.near_me_rounded` in a 40 dp primary circle + `AppStrings.appName`),
     title `AppStrings.welcomeTitle` (headlineSmall), caption `AppConfig.campusName`.
   - Then: label `AppStrings.modeQuestion` and two large cards (min height 96, icon tile + title +
     one-line description + chevron), visitor card first. Press: `AnimatedScale` 0.98, 120 ms.
   - Sequence: route draws, then text fades + rises 12 dp (280 ms, easeOutCubic), then cards
     the same with 60 ms stagger. Use ONE `AnimationController` with `Interval`s. Total < 1.6 s.
   - Play only on first launch (`shared_preferences` key `intro_seen`) and never when
     `MediaQuery.disableAnimationsOf(context)` is true: show the final frame instead.
   - Visitor card -> `/visitor/welcome`. Admin card -> `/admin` (redirect handles login).
   - Save `last_mode` (`visitor` | `admin`). On launch, if `last_mode` is set, go straight to
     `/visitor/welcome` (prefilled, one tap) or `/admin`.
   `mode_switch_button.dart`: small reusable `IconButton` / menu item helpers.
   Time guard: if Phase 0 is running late, build the screen static now (final frame) and add the
   animation in Task B8. The core flow matters more than the intro.
4b. `lib/features/mode/visitor_session.dart`: `visitorSessionProvider` per contract 8.3.
4c. `lib/features/mode/visitor_name_screen.dart` at route `/visitor/welcome` (register it in
   `visitor_routes.dart`): back arrow to `/`, title `AppStrings.askName`, one `TextField`
   (label "Your name", `textCapitalization: TextCapitalization.words`, `AutofillHints.name`,
   max 40, prefilled from `visitor_name`, autofocus, `textInputAction: done` submits), helper
   `AppStrings.nameHelper`. Validation: 2-40 characters after trim, else "Enter at least 2 characters".
   Bottom (above keyboard, SafeArea): FilledButton `AppStrings.continueLabel` and TextButton
   `AppStrings.continueAsGuest`. Both call `visitorSession.start(name or 'Guest')` WITHOUT awaiting
   the network write, then `context.go('/visitor')`.
5. `design/tokens.dart`: copy contract 9.1 exactly.
6. `design/section_style.dart`: contract 9.2 (`SectionStyle.of(iconKey)` + `tintFor(context)`
   picking light or dark values by `Theme.of(context).brightness`).
7. `design/app_theme.dart`: `AppTheme.light()` and `AppTheme.dark()` per contract 9.3 and 9.4,
   Inter via `GoogleFonts.interTextTheme`, `ColorScheme` built from tokens.
8. `widgets/`: every widget in contract 9.5, matching its spec. Widgets that need data
   (`OfflineBanner`) use providers from `core_providers.dart` (Member A). If not pushed yet,
   write the widget against the provider name in the contract and it will compile after the pull.
   `CampusMap` uses `userAgentPackageName: 'pk.edu.cui.campusnav'`.
9. `geo/geo_utils.dart`: every function in contract 8.5 as static methods on `GeoUtils`.
   `projectOnPolyline`: convert to local metres with an equirectangular projection around the
   first point (`x = dLng * cos(lat0) * 111320`, `y = dLat * 111320`), project onto each segment,
   keep the closest; return metres along the line, perpendicular offset, segment index, snapped point.
10. Quick unit tests in `test/core/geo_utils_test.dart`: distance of a 100 m north
    offset is 100 +/- 1 m; bearing north = 0, east = 90; `turnAngle(350, 10) == 20`;
    projection of a point beside a straight line returns the expected along-distance.
11. Export everything from `lib/core/core.dart`. Push. Tell Member A "shell and design system pushed".

After Phase 0, `main.dart`, `app.dart`, `app_router.dart` and `pubspec.yaml` are frozen.

**Checkpoint at minute 25:** the app opens on the mode select screen with `AppTheme`. Add a
temporary `/visitor` route showing `SkeletonGrid` and then the section names from
`sectionsProvider` after Member A seeds the sample campus.

## PHASE 1 (minutes 30-90): Visitor mode features

All packages are already in `pubspec.yaml` from Phase 0.

### Folder structure
```
lib/router/visitor_routes.dart  # final List<RouteBase> visitorRoutes = [...]
lib/features/visitor/
├── home/visitor_home_screen.dart
├── search/                   # search_providers.dart, search_screen.dart
├── sections/visitor_section_screen.dart
├── details/details_screen.dart
└── navigation/
    ├── logic/                # PURE DART: nav_models.dart, path_builder.dart,
    │                         # direction_builder.dart, nav_progress.dart, position_source.dart
    ├── state/navigation_controller.dart
    └── ui/                   # start_point_sheet.dart, navigation_screen.dart, step_card.dart,
                              # nav_bottom_panel.dart, arrival_card.dart
```
Prefix visitor screen classes with `Visitor` where an admin screen could have the same name.

### Routes (`visitor_routes.dart`, every path under /visitor)
```
/visitor                                     VisitorHomeScreen
/visitor/search                              SearchScreen
/visitor/sections/:sid                       VisitorSectionScreen
/visitor/locations/:id                       DetailsScreen
/visitor/locations/:id/navigate?start=route|gps&sim=1   NavigationScreen
```
Use query parameters, not `extra`, so the state survives a hot restart.

### Task B1 (P0, 12 min): Visitor home (`/visitor`)
- No marketing hero. Top: small caption `AppConfig.campusName` (bodyMedium, inkMuted) and title
  "Where do you need to go?" (headlineSmall).
- Search field look-alike (tap target 52 dp, `Icons.search_rounded`, text "Search rooms, teachers, labs")
  that pushes `/visitor/search`. Wrap in `Hero(tag: 'search')` so it flows into the real field.
- Under the title, if the session name is not Guest: `AppStrings.greeting(name)` (bodyMedium, inkMuted).
- App bar: no title, trailing `IconButton(Icons.admin_panel_settings_rounded, tooltip: 'Admin mode')` -> `context.go('/admin')`.
  System back on this screen goes to the mode select screen (`/`).
- `OfflineBanner`.
- Label "Browse by section" (titleMedium), then `GridView.builder` 2 columns of `SectionCard` with
  counts from `locationCountsProvider`. Use `SliverGrid` inside a `CustomScrollView`; card aspect
  ratio flexible (use `mainAxisExtent: 132`) so long names wrap to 2 lines without overflow.
- Loading `SkeletonGrid(6)`, error `ErrorView`, empty `EmptyState(Icons.map_rounded, "No sections yet",
  "Campus locations will appear here as soon as the admin adds them.")`.
- Data is live: new sections appear without refresh. Do not add pull-to-refresh.

### Task B2 (P0, 10 min): Section screen (`/visitor/sections/:sid`)
- App bar title = section name; `SectionBadge` below the title area plus "N locations".
- `ListView.builder` of `LocationTile(showSection: false)` with chevron; tap -> details.
- Empty: `EmptyState(section icon, AppStrings.noLocationsIn(name), "Check back later or search all locations.", action "Search" -> /visitor/search)`.
- If the section disappears (deleted by admin while open): show EmptyState "This section was removed"
  with action "Back to sections".

### Task B3 (P0, 12 min): Search (`/visitor/search`)
`search_providers.dart`:
- `searchQueryProvider` (`Notifier<String>`).
- `searchResultsProvider`: derived from `locationsProvider` + `sectionsProvider`. Normalise query
  and fields (lowercase, trim, collapse spaces). Match if EVERY query word is contained in
  `name + room + personName + building + floor + description + sectionName`.
  Rank: name starts with query (0), name contains (1), personName or room contains (2), others (3);
  then alphabetical.
UI:
- `TextField` autofocus, `Hero(tag: 'search')`, clear button, `textInputAction: search`.
- Empty query: helper text "Search by room, teacher, lab or building" and suggestion chips
  ("Lab", "Exam hall", "Dr.", "Block A") that fill the field.
- Results: `LocationTile(showSection: true)` (shows `SectionBadge`), result count "3 results".
- No results: `EmptyState(Icons.search_off_rounded, AppStrings.noResultsFor(q), "Check the spelling or browse by section.")`.
- No debounce needed (small dataset). No animation on results.

### Task B4 (P0, 15 min): Details (`/visitor/locations/:id`)
`CustomScrollView`:
1. Header: if `imageUrl`, 16:9 image (`cloudinaryTransform(url, w: 1600, h: 900)`, `cached_network_image`,
   placeholder surfaceMuted, error falls back to the icon block) wrapped in `Hero('loc-img-{id}')`;
   otherwise a 160 dp tinted block with the large section icon (same Hero tag).
2. Name (titleLarge, wraps), `SectionBadge` (tap -> section screen).
3. Info card with `InfoRow`s: Building, Floor, Room, Person in charge, Description (hidden when empty).
4. "Location" card: non-interactive `CampusMap` (height 180, radius lg) with `DestinationPin`.
5. Route status card:
   - With route: `Icons.route_rounded` start colour, "Walking route from Main Gate",
     "240 m · 3 min walk" (tabular, from `polylineLength`, `formatEta`).
   - Without: `Icons.near_me_rounded` inkMuted, `AppStrings.directPathNote`.
6. Sticky bottom bar (SafeArea): FilledButton.icon `Icons.navigation_rounded` "Start navigation"
   -> opens the start point sheet.
- If the location is deleted while open: EmptyState "This location was removed" + back action.
- Live: if the admin edits the location, the details update in place.

### Task B5 (P0, 6 min): Start point sheet
Modal bottom sheet, title "Choose a start point":
- Radio list:
  - `route.startName` (or `AppStrings.mainGate`), subtitle "Provided start point" (default selected).
  - `AppStrings.myLocation`, subtitle "Uses GPS".
- `SwitchListTile` "Simulate walk", subtitle "Use indoors or when GPS is weak", default ON.
- FilledButton "Start" -> `/visitor/locations/:id/navigate?start=route|gps&sim=1|0`.

### Task B6 (P0 logic, 20 min): Navigation engine (pure Dart, `navigation/logic/`)

`nav_models.dart`:
```dart
enum StepKind { depart, straight, left, right, uTurn, note, arrive }
class DirectionStep { final StepKind kind; final String instruction; final double startAlong; final double length; final LatLng at; }
class NavPlan { final List<LatLng> path; final List<DirectionStep> steps; final double totalMeters; final bool isDirect; final String startName; }
```

`path_builder.dart` `NavPlan buildPlan({CampusRoute? route, required CampusLocation dest, required StartMode mode, LatLng? gps})`:
- route + start=route: path = route waypoints; ensure last point is `dest.point` (append if > 10 m away).
- route + start=gps: find the nearest waypoint index `k` to gps; path = `[gps, ...waypoints.sublist(k)]`.
- no route: start = gps if mode gps, else `GeoUtils.offset(AppConfig.campusCenter, 0, -180)` named
  Main Gate; path = `[start, dest.point]`, `isDirect = true`.
- Remove consecutive points closer than 2 m.

`direction_builder.dart` `List<DirectionStep> buildSteps(path, notesByIndex, startName, dest)`:
- Step 0 depart: "Head {compassName(bearing0)} from {startName}".
- For each interior vertex i: `a = turnAngle(bearing(i-1,i), bearing(i,i+1))`.
  |a| < 30: merge into the current straight; 30 <= |a| <= 150: "Turn right" / "Turn left"
  (a > 0 is right); |a| > 150: "Turn around".
- If waypoint i has a note: the step at that vertex uses the note as its instruction
  (kind `note`), still with the turn icon if there is a turn.
- Final step arrive: "Arrive at {dest.name}" with detail line `dest.placeLine`.
- `startAlong` = cumulative metres to the vertex; `length` = metres to the next step.
- Each step's display text: instruction + "in 40 m" handled in UI from progress.

`nav_progress.dart` `NavProgress compute(NavPlan plan, LatLng user)`:
- `projectOnPolyline` -> `along`. `remaining = total - along`.
- `activeStep` = last step with `startAlong <= along + 3`; `toNext` = next step `startAlong - along`.
- `arrived` = distance(user, dest) <= `AppConfig.arrivalMeters` OR remaining <= 5.
- `heading` = bearing of the current segment.
- No off-route banner (indoor GPS drift would trigger it falsely during judging).

`position_source.dart`:
```dart
abstract class PositionSource { Stream<LatLng> get stream; void dispose(); }
class GpsPositionSource implements PositionSource   // Geolocator.getPositionStream(accuracy: high, distanceFilter: 2)
class SimulatedPositionSource implements PositionSource {
  // Timer.periodic(200 ms). Each tick: along += walkingSpeedMps * 0.2 * speedMultiplier;
  // emit GeoUtils.pointAtDistance(path, along). Stops at the end. speedMultiplier is settable: 1, 4, 8.
}
```
Write unit tests for `direction_builder` (an L-shaped path gives depart, one turn, arrive with the
correct side) and `nav_progress` (a user halfway along gets the right remaining distance).

### Task B7 (P0 UI, 20 min): Navigation screen
`navigation_controller.dart`: autoDispose `Notifier` family by `(locationId, startMode, simulate)`
holding `NavPlan`, `NavProgress`, user position, `isSimulated`, `speed`, `followUser`, `status`
(locating | navigating | arrived | error). On build:
1. Read location and route from providers.
2. If start=gps: check permission (same flow as below). Get the current position (timeout 10 s).
   If it fails, or the position is farther than `AppConfig.offCampusMeters` from the campus centre,
   switch to start=route and emit a one-time message "You seem to be off campus. Starting from Main Gate."
3. Fire `logNavigation(visitId, location)` once (if a session exists; ignore errors).
4. Build the plan. Start a `PositionSource` (simulated if `simulate`, else GPS). Listen and
   recompute progress. Cancel subscriptions in `ref.onDispose`.

Screen layout (`Stack`):
- Full-screen `CampusMap` with: traveled + remaining `routePolyline`, `StartPin`, `DestinationPin`,
  `UserDot(heading)`. On open, fit camera to the path bounds with 64 dp padding.
  When `followUser`, move the camera to the user on each update (keep zoom). Any user drag on the
  map sets `followUser = false` and shows a "Recenter" FAB (`Icons.my_location_rounded`).
- Top: `StepCard` (floating, surface, radius lg, shadow): 48 dp primary-container circle with the
  step icon (`Icons.straight_rounded`, `turn_left_rounded`, `turn_right_rounded`, `u_turn_left_rounded`,
  `info_rounded` for notes, `flag_rounded` for arrive), instruction (titleMedium, 2 lines), "in 40 m"
  (tabular). `AnimatedSwitcher` keyed by step index (fade + 8 dp slide, `WfMotion.base`).
  If `isDirect`, a small warning line under it: `AppStrings.directPathNote`.
- Bottom: `NavBottomPanel` (surface, top radius xl, SafeArea): "240 m · 3 min walk" (titleMedium, tabular),
  destination name + `placeLine`, `LinearProgressIndicator` (along / total), row of actions:
  "Steps" (opens a sheet listing all steps with the active one highlighted), "Fit route" icon,
  speed `SegmentedButton` 1x / 4x / 8x (only when simulated), and OutlinedButton "End".
- `ArrivalCard` when arrived: replaces the bottom panel. `Icons.flag_rounded` in a destination-colour
  circle, `AppStrings.arrived`, location name, building · floor · room, description, FilledButton "Done"
  (pops to details). Fade + scale-in `WfMotion.enter`, `HapticFeedback.mediumImpact()` once.
- Loading state "Finding your position..." with a small progress indicator over the map.
- Keep the screen awake is NOT needed; skip packages for it.

Permission handling (GPS start), never crash:
```
service off       -> dialog "Location is off" with "Use Main Gate instead" and "Open settings"
denied            -> request once; still denied -> fall back to start=route + SnackBar "Location permission denied. Starting from Main Gate."
deniedForever     -> same fallback + SnackBar action "Settings" (Geolocator.openAppSettings)
```

### Task B8 (P1, 5 min): polish pass
- `OfflineBanner` on home, section, search and details.
- Check 360 dp width, text scale 1.3, dark mode (dark tiles via `CampusMap`).
- Reduced motion: all durations via `WfMotion.of`.
- Run the `anti-ui-slop` finish gate (or contract 9.9 manually) and fix what fails.

---

## DEFINITION OF DONE (verify each line yourself)

- [ ] Welcome animation plays once on first launch, is skipped under reduced motion, never stutters.
- [ ] Visitor card -> name step -> home; "Continue as guest" works; name is prefilled next launch.
- [ ] A visit appears in the admin log on another phone within seconds; starting navigation adds the destination.
- [ ] Mode select opens Visitor and Admin; last mode is remembered; the admin icon on visitor home works.
- [ ] Visitor home shows sections with correct counts; new admin sections appear live (no refresh).
- [ ] Section screen lists only that section's locations; empty message shows the section name.
- [ ] Search finds by location name, teacher name, room, building and section; clear no-results message.
- [ ] Details show photo (or icon), section badge, all saved fields, mini map, route status.
- [ ] Navigation from Main Gate with simulation: route line, moving dot, steps change, notes appear,
      remaining distance and ETA fall, arrival card + haptic.
- [ ] Navigation from GPS works on a phone; off-campus or denied permission falls back gracefully.
- [ ] Location without a route shows the direct path with the note.
- [ ] Offline banner appears in airplane mode and cached data still shows.
- [ ] No overflow at 360 dp and text scale 1.3; dark mode readable.
- [ ] `flutter analyze` clean, geo and direction tests pass, `flutter build apk --release` works and the
      release APK shows map tiles (INTERNET permission in main manifest).

Finally, write `docs/VISITOR_NOTES.md`: 10 bullet points I can use to explain Visitor mode, the mode shell and the design system to
judges (design system, live data, search ranking, path building, step building, progress projection,
simulation, permission fallbacks).
