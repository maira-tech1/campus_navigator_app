# Member A: Admin mode prompt (single app, two modes) (paste into your AI coding tool)

Paste everything below the line into Claude Code / Cursor at the repo root.
Paste Phase 0 first. Paste Phase 1 only after the 25-minute checkpoint.

---

## ROLE AND CONTEXT

You are a senior Flutter engineer building the **Admin mode** of "Campus Navigator" for a
2-hour university competition (VisioSpark 2026, COMSATS Wah). It is ONE Flutter app with two
modes (Admin and Visitor) chosen on a launch screen. A second developer builds Visitor mode in
parallel in the same app. Both modes share `lib/core`. You work only in the folders the contract
gives to Member A.

**Before writing any code, read `docs/CONTRACT.md` completely.** It defines the architecture,
Realtime Database schema, rules, shared providers, design system tokens, shared widgets, wording
and file ownership. Follow it exactly. If something in this prompt conflicts with the contract,
the contract wins. Ask me before changing anything the contract marks as owned by Member B.

If these skills are available, use them: `ui-ux-pro-max` (stack: flutter) for UI decisions,
`anti-ui-slop` finish gate before you report a screen done, `animate` principles (translated to
Flutter, motion only where section 9.7 allows). Do not use web-only guidance (HTML/CSS) for Flutter.

Hard rules:
- Flutter stable, Material 3, Riverpod v3 with hand-written providers, go_router. No codegen.
- Use ONLY tokens, theme, strings and widgets from `lib/core`. No raw hex colours, no raw
  font sizes, no new icon packages, no emoji.
- Widgets never call `FirebaseDatabase` directly. They use `campusRepositoryProvider` and the
  shared providers.
- Every list: loading skeleton, error with retry, empty state. Every delete: `ConfirmDialog`.
  Every save: SnackBar + light haptic. Every screen: `SafeArea`, no overflow at 360 dp width and
  text scale 1.3.
- Keep files small: one screen per file, private widget classes instead of helper methods.
- After each task, run `flutter analyze` and fix all errors before moving on.

---

## PHASE 0 (minutes 5-25): shared data layer in `lib/core`

You own: `lib/core/config/`, `models/`, `data/`, `media/`.

1. Pull Member B's scaffold first (packages are already added). Do not edit `pubspec.yaml`.
2. `config/app_config.dart` and `config/app_strings.dart` exactly as contract 8.1 and 9.6.
3. Models in `models/` per contract section 6: `Section`, `CampusLocation`, `Waypoint`,
   `CampusRoute`, `Visit`, `VisitNavigation`. Defensive `fromMap` (num to double, list-or-map waypoints, missing optionals).
   Add `placeLine` and `point` getters.
4. `data/campus_repository.dart` with the exact API in contract 8.2.
   - `watchSections`: `ref('sections').onValue`, map snapshot children to models, sort by
     `order` then name. Same pattern for locations (sort by name) and routes (map by key).
   - `watchConnected`: `ref('.info/connected').onValue` to bool.
   - `createSection`: `push()` key, write with `ServerValue.timestamp` for createdAt/updatedAt,
     `order` = `DateTime.now().millisecondsSinceEpoch`.
   - `deleteSectionCascade(sid)`: query `locations` `orderByChild('sectionId').equalTo(sid)`
     with `.get()`, build one map `{ 'sections/sid': null, 'locations/lid': null, 'routes/lid': null, ... }`,
     call `ref().update(map)` once (atomic).
   - `deleteLocation(lid)`: `ref().update({'locations/lid': null, 'routes/lid': null})`.
   - `saveRoute(r)`: `ref('routes/${r.locationId}').set(r.toMap())`.
   - `seedSampleCampus()`: build everything from `seed_data.dart` into ONE `update()` call.
   - `logVisit(name)`: `ref('visits').push()`, set `{name, at: ServerValue.timestamp}`, return key.
   - `logNavigation(visitId, l)`: `ref('visits/$visitId/navigations').push().set({locationId, locationName, at: ServerValue.timestamp})`.
   - `watchVisits`: `ref('visits').orderByChild('at').limitToLast(limit).onValue`, parse, sort newest first.
   - `clearVisits`: `ref('visits').remove()`.
   - Paste the NEW rules from contract section 7 (per-node read, no root read). Keep-synced only
     on sections, locations, routes (contract 8.2).
5. `data/seed_data.dart`: the table in contract 8.4. Positions are metre offsets from
   `AppConfig.campusCenter`; use `GeoUtils.offset` (Member B writes `geo_utils.dart`; if it is not
   pushed yet, add a private `_offset` with: `lat + north/111320`, `lng + east/(111320*cos(lat rad))`
   and switch later). Every route's first waypoint is Main Gate at (0, -180); the last waypoint is
   the location itself, carrying the note from the table if one exists.
6. `data/core_providers.dart`: every provider in contract 8.3.
   `locationsBySectionProvider(sid)` returns `AsyncValue` filtered from `locationsProvider`
   (use `whenData`). `locationCountsProvider` counts from the current locations value (empty map while loading).
7. `media/cloudinary_url.dart` as contract 8.6.
8. Export everything from `lib/core/core.dart`.
9. `data/auth_providers.dart`: `authStateProvider`, `isAdminProvider`, `authRefreshListenableProvider`
   exactly as contract 8.3 (Member B's router depends on these names).
10. At the repo root run `flutterfire configure` as contract section 5 step 4 and push
    `lib/firebase_options.dart`. Check main manifest permissions and `minSdk` (contract section 5).
11. Push. Tell Member B "data layer pushed".

**Checkpoint at minute 25:** the app starts on the mode select screen. Add a temporary
`/admin` route to `admin_routes.dart` showing the count from `sectionsProvider` and a button that
calls `seedSampleCampus()`. Log in through a temporary minimal login (or Task A1 if done) so the
write is allowed. Replace the temporary screen in Phase 1.

---

## PHASE 1 (minutes 30-90): Admin mode features

All packages are already in `pubspec.yaml` (Member B added the full list in Phase 0).
Do not edit `main.dart`, `app.dart` or `router/app_router.dart` (Member B owns them).

### Folder structure
```
lib/router/admin_routes.dart        # final List<RouteBase> adminRoutes = [...]
lib/features/admin/
├── auth/                           # admin_login_screen.dart
├── sections/                       # admin_sections_screen.dart, section_editor_sheet.dart
├── locations/                      # admin_locations_screen.dart, location_form_screen.dart,
│                                   # map_picker_screen.dart, cloudinary_uploader.dart, location_form_controller.dart
├── routes/                         # route_editor_screen.dart, route_editor_controller.dart, waypoint_sheet.dart
└── visitors/                       # visitor_log_screen.dart
```
Prefix admin screen classes with `Admin` where a visitor screen could have the same name.

### Routes (`admin_routes.dart`, every path under /admin)
```
/admin/login                          AdminLoginScreen
/admin                                AdminSectionsScreen (dashboard)
/admin/sections/:sid                  AdminLocationsScreen
/admin/locations/new?sid=             LocationFormScreen (create)
/admin/locations/:id/edit             LocationFormScreen (edit)
/admin/locations/:id/route            RouteEditorScreen
/admin/visitors                       VisitorLogScreen
/admin/pick-location                  MapPickerScreen, returns LatLng via context.pop(latLng); pass initial point as `extra`
```
The auth redirect is already in `app_router.dart` (contract 8.3) and uses your `isAdminProvider`.
If a user signs in with an email that is not `AppConfig.adminEmail`, sign them out and show
"This account is not an admin." on the login screen.

### Task A1 (P0, 8 min): Login
- Title `AppStrings.appName` with the "ADMIN" pill, caption "Sign in to manage sections, locations and routes".
- Back button returns to the mode select screen (`context.go('/')`).
- Email field (`autofillHints: [AutofillHints.email]`, keyboard email, next) and password field
  (`AutofillHints.password`, show/hide toggle, done submits). Wrap in `AutofillGroup`.
- Inline error under the form mapped from `FirebaseAuthException.code`:
  `invalid-credential`/`wrong-password`/`user-not-found` -> "Email or password is incorrect.";
  `network-request-failed` -> "No internet connection."; default -> "Sign in failed. Try again."
- FilledButton "Sign in" with progress indicator while loading, disabled while loading.

### Task A2 (P0, 15 min): Sections dashboard (`/admin`)
- App bar: title "Sections", trailing "ADMIN" pill (primaryContainer bg) and a menu with
  "Visitors" (`/admin/visitors`), "Switch to visitor mode" (`context.go('/visitor')`, stays signed in)
  and "Sign out" (signs out, goes to `/`). Also make the stats row's 4th card "Visitors today"
  (count from `visitsProvider` where `at` is today) tappable to `/admin/visitors`.
- `OfflineBanner` at the top.
- Stats row (P2 but cheap): three compact stat cards "Sections", "Locations", "Routes" with
  tabular numbers from the providers.
- List of `SectionCard(dense: true)` with count from `locationCountsProvider`, `trailing`
  = `PopupMenuButton` with "Rename" and "Delete". Tap opens `/admin/sections/:sid`.
- FAB.extended "New section" with `Icons.add_rounded`.
- Empty state: icon `Icons.map_rounded`, title "No sections yet", message "Create your first
  section or load the sample campus to start.", primary action "Load sample campus"
  (calls `seedSampleCampus`, SnackBar "Sample campus loaded"), secondary TextButton "Create section".
- Loading: `SkeletonList(6)`. Error: `ErrorView` with retry (`ref.invalidate(sectionsProvider)`).

### Task A3 (P0, 10 min): Section editor bottom sheet (create and rename)
- `showModalBottomSheet(isScrollControlled: true)`, padding includes `MediaQuery.viewInsetsOf(context).bottom`.
- Title "New section" or "Rename section". Name field (label "Section name", max 40, counter shown).
- Icon picker: `Wrap` of 7 selectable tiles (one per iconKey, contract 9.2), selected tile gets a
  2 dp primary border and a check; each tile has a `Semantics` label.
- Validation: required; unique case-insensitive against current `sectionsProvider` value
  (ignore itself when renaming) -> "A section with this name already exists."
- Save -> repository -> close -> SnackBar "Section created" / "Section renamed".
- Delete flow (from the menu): `ConfirmDialog` title `Delete "Labs"?`, message
  "This also deletes 2 locations and their routes. This cannot be undone." (use the real count;
  if 0: "This section has no locations."), confirm "Delete", destructive. Then
  `deleteSectionCascade`, SnackBar "Section deleted".

### Task A4 (P0, 12 min): Section locations screen (`/admin/sections/:sid`)
- App bar: section name + `SectionBadge` under it (or as subtitle).
- `ListView.builder` of `LocationTile` with `trailing` = route status chip:
  "Route ready" (start colour, `Icons.route_rounded`) or "No route yet" (warning outline), plus
  a `PopupMenuButton`: "Edit", "Edit route", "Delete".
- `Dismissible` swipe-to-delete (end-to-start, danger background with `Icons.delete_rounded`),
  `confirmDismiss` -> `ConfirmDialog` "Delete Computer Lab 3? Its route will also be deleted."
- Tap tile -> edit form. FAB.extended "Add location" -> `/admin/locations/new?sid=:sid`.
- Empty: `EmptyState(icon from section style, title AppStrings.noLocationsIn(name), message "Add the first location for this section.", action "Add location")`.
- If the section was deleted while open (provider returns null), go to `/admin`.

### Task A5 (P0, 20 min): Location form (create and edit)
Controller: `location_form_controller.dart` (`Notifier`/`AutoDisposeNotifier` family by id) holding
draft fields, picked `LatLng?`, `imageUrl?`, upload progress, saving flag, dirty flag.

Layout (scrollable, gutter 16, sections separated by 24):
1. **Photo card** (P1): 16:9 rounded `lg` area. Empty: surfaceMuted with `Icons.add_a_photo_rounded`
   and "Add a photo (optional)". Tap -> bottom sheet "Take photo" / "Choose from gallery".
   `ImagePicker().pickImage(source, maxWidth: 1600, imageQuality: 75)`. Upload immediately with
   `CloudinaryUploader` (below), show a `LinearProgressIndicator` overlay; on success show the image
   (`cached_network_image` with `cloudinaryTransform(url, w: 1600, h: 900)`), with "Replace" and
   "Remove" buttons. On failure: inline error "Photo upload failed. Check internet and try again."
   The form must still save without a photo.
2. **Details**: Name* ("Location name", hint "e.g. Computer Lab 3"), Section* (dropdown of
   sections showing icon + name; preselected from `sid`; changing it moves the location),
   Building* ("e.g. Academic Block C"), Floor (hint "e.g. Ground, 1st, 2nd"), Room (hint "e.g. C-003"),
   Person in charge (hint "e.g. Dr. Ahmed Raza", helper "Visitors can search by this name"),
   Description (3-5 lines, max 200, hint "e.g. Entrance is at the back of Block C").
3. **Position card**: non-interactive `CampusMap` mini map (height 160) with `DestinationPin`
   at the picked point, coordinates in bodyMedium tabular ("33.77140, 72.75180"), buttons
   "Pick on map" (pushes `/admin/pick-location` with current point, awaits `LatLng`) and
   "Use my location" (geolocator, see permission handling below). If no point: map centred on
   campus, message "No position set yet" in warning colour. Position is required.
4. Sticky bottom bar (SafeArea): FilledButton "Save location" (shows progress while saving,
   disabled while uploading photo).

Behaviour:
- Validate with `Form` + `GlobalKey<FormState>`; position missing -> scroll to the card and show its error.
- Save -> `saveLocation` -> haptic + SnackBar. On create: pop back to the list and show SnackBar
  "Location saved" with action "Add route" -> `/admin/locations/:newId/route`.
- Edit mode: app bar title "Edit location", menu with "Delete" (confirm) and "Edit route".
- `PopScope`: if dirty, `ConfirmDialog` "Discard changes?" / "Discard".
- Dispose all `TextEditingController`s.

`cloudinary_uploader.dart`:
```dart
// POST https://api.cloudinary.com/v1_1/<cloud>/image/upload
// multipart fields: file, upload_preset = AppConfig.cloudinaryUploadPreset, folder = 'campus-navigator'
// Parse JSON 'secure_url'. Throw a typed exception on non-200 or missing url. Timeout 30 s.
```
Use `http.MultipartRequest`; report progress coarsely (indeterminate is acceptable).

### Task A6 (P0, 8 min): Map picker (`/admin/pick-location`)
- Full-screen `CampusMap` (interactive). A `DestinationPin` FIXED at the screen centre (overlay in a
  `Stack`, not a map marker); the user pans the map under it (ride-hailing style).
- Top floating card: "Move the map to place the pin" + live coordinates from
  `MapController.camera.center` (listen to `mapEventStream`).
- FAB "My location" (`Icons.my_location_rounded`) recentres on GPS.
- Bottom bar: FilledButton "Set location here" -> `context.pop(center)`.

### Task A7 (P0 manual, P2 GPS; 15 min): Route editor (`/admin/locations/:id/route`)
Controller `route_editor_controller.dart` (autoDispose `Notifier` family by locationId) with:
`startName`, `List<Waypoint> points`, `mode` (tap | record), `isRecording`, `permissionError`,
`saving`. Load an existing route on open.

Screen:
- Full-screen `CampusMap`, initial fit to the destination (and existing points).
- Layers: `routePolyline(points)`, `WaypointMarker(i)` for each point (first point shows `StartPin`),
  `DestinationPin` at the location.
- Top floating card (surface, radius lg, small shadow): location name; text field
  "Start point name" (default `AppStrings.mainGate`); `SegmentedButton` "Tap to add" | "Record GPS".
- Tap mode: map `onTap` appends a waypoint. Tapping a marker opens `waypoint_sheet.dart`:
  note field ("e.g. Take the stairs to the 2nd floor") with Save, and "Delete point" (danger).
- Record mode: big FilledButton "Start recording" / "Stop"; subscribe to
  `Geolocator.getPositionStream(locationSettings: LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 3))`
  and append points; show "12 points · 86 m" live. Cancel the subscription on stop and in `ref.onDispose`.
- Bottom bar: "Undo" (removes last), "Clear" (confirm), total length (`formatDistance`), FilledButton "Save route".
- Save validation: at least 2 points, else SnackBar "Add at least 2 points: the start and the path."
  If the last point is more than 10 m from the destination, append the destination automatically.
  `source` = record or manual. Save -> SnackBar "Route saved" -> pop.
- Menu: "Delete route" (confirm).

Permission handling (location form + map picker + route editor), never crash:
```
serviceEnabled? no  -> SnackBar "Turn on location services" + action "Settings" (openLocationSettings)
permission denied   -> request once; still denied -> inline banner "Location permission is off. You can still tap the map."
deniedForever       -> banner with button "Open settings" (Geolocator.openAppSettings)
```
Record mode falls back to tap mode when permission is missing.

### Task A9 (P1, 8 min): Visitor log (`/admin/visitors`)
- App bar "Visitors" + "ADMIN" pill, menu "Clear log" (`ConfirmDialog` "Clear the visitor log?",
  "All visit records are deleted. This cannot be undone.", destructive) -> `clearVisits`.
- Summary line: `AppStrings.visitorsToday(n)` (tabular).
- List grouped by day with sticky-looking small headers "Today", "Yesterday", or "28 Nov 2026".
  Each row: 40 dp circle avatar with the name's first letter (surfaceMuted bg, ink text; "Guest"
  uses `Icons.person_outline_rounded`), name (titleMedium, 1 line), time "11:42 AM · 3 min ago"
  (bodyMedium, inkMuted, tabular). If navigations exist: a `Wrap` of small chips
  "`Icons.navigation_rounded` Computer Lab 3" (max 3, then "+2").
- Relative time refreshes every 60 s (a `Timer` in a small `StatefulWidget`, cancelled in dispose).
- Live: new visits appear at the top with no refresh. No entrance animation.
- Empty: `EmptyState(Icons.groups_rounded, AppStrings.noVisitors, "Visits appear here when someone opens Visitor mode.")`.
- Loading `SkeletonList(6)`, error `ErrorView`.

### Task A8 (P1, 5 min): polish pass
- `OfflineBanner` on dashboard and section screens.
- Writes while offline: RTDB queues them; still show SnackBar "Saved. Will sync when online." if
  `connectedProvider` is false.
- Check every screen at 360 dp width, text scale 1.3, dark mode.
- Run the `anti-ui-slop` finish gate (or contract 9.9 manually) and fix what fails.

---

## DEFINITION OF DONE (verify each line yourself)

- [ ] Mode select > Admin opens login; login works; wrong password shows the inline error; non-admin email is rejected.
- [ ] "Switch to visitor mode" and back works; "Sign out" returns to mode select; `/admin` paths are blocked when signed out.
- [ ] "Load sample campus" creates 4 sections x 2 locations, 4 routes, in one write.
- [ ] Create, rename (duplicate name blocked), delete section with real cascade counts.
- [ ] Add, edit, move-to-another-section, delete location; position required; photo optional.
- [ ] Photo uploads to Cloudinary and shows in Visitor mode (also on a second phone).
- [ ] Route editor: tap points, notes, undo, clear, save; route chip turns "Route ready".
- [ ] Visitor log updates live when a visitor enters a name on another phone; shows navigations; "Clear log" works.
- [ ] Denied location permission never crashes and offers the tap alternative.
- [ ] No overflow at 360 dp and text scale 1.3; dark mode readable.
- [ ] `flutter analyze` clean. `flutter build apk --release` succeeds and the release APK shows
      map tiles and data (INTERNET permission in main manifest).

Finally, write `docs/ADMIN_NOTES.md`: 10 bullet points I can use to explain Admin mode to
judges (data model, rules, cascade delete, Cloudinary, route editor logic, offline cache).
