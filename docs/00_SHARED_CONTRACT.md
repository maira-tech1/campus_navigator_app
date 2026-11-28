# Campus Navigator: Shared Contract (both members, both AI tools)

Save this file in the repo as `docs/CONTRACT.md`. Both AI tools must read it before writing code.
This file is the single source of truth for architecture, data, design and wording.
Nobody changes it after the 25-minute checkpoint without telling the other member.

---

## 1. Winning strategy in one paragraph

Build **one Flutter app with two modes**: Admin and Visitor, chosen on a launch screen. Both modes
share one `lib/core` layer (models, repository, theme, widgets, map), so they are consistent by
construction. Data lives in **Firebase Realtime Database**, so the same APK on two phones (one in
Admin mode, one in Visitor mode) syncs live: when the admin creates a section, it appears on the
visitor phone within a second. That live sync is the demo moment, and the app still works on one
phone by switching modes. Navigation is map-based with a drawn route, turn-by-turn steps, a moving
user marker (GPS or simulated walk) and an arrival card. Photos use **Cloudinary** because Firebase
Storage is not available on the free Spark plan.

---

## 2. Judging criteria mapped to features

| Criteria (marks) | What wins the marks | Owner |
|---|---|---|
| Admin section and location management (20) | Section create, rename, delete with cascade warning. Location add, edit, delete, move to another section. Map picker. Photo upload. | Admin |
| User browsing and search (20) | Section grid with counts, locations under the correct section, search by name, teacher, room, building, section. Live updates. | Visitor |
| Details and navigation (25) | Clear details screen with photo, info rows, mini map. Navigation map with route line, start and destination pins, step card, remaining distance, ETA, simulated walk, arrival card. | Visitor (+ Admin route editor) |
| UI and UX (20) | One design system in `lib/core`, same widgets and words in both modes, empty, loading, error and offline states, confirm dialogs, fits 360 dp phones, dark mode. | Both |
| Visitor log (bonus, 0 marks but strong demo moment) | Name step on entry, admin sees "Ali, 2 min ago, navigated to Computer Lab 3" live. | Both |
| Reliability and demo (15) | Seeded sample campus, no crashes on denied permissions, offline cache, two phones live demo rehearsed twice, release APKs. | Both |

Camera or AR guidance is optional and earns no extra marks. Do not build it.

---

## 3. Stack and services (all free)

| Concern | Choice | Notes |
|---|---|---|
| Framework | Flutter stable, Dart 3, Material 3 | Android target only |
| State | `flutter_riverpod` (v3, hand-written providers, no codegen) | `StreamProvider`, `Provider.family`, `Notifier` |
| Navigation | `go_router` | One router: `/` mode select, `/admin/...`, `/visitor/...` |
| Database | Firebase Realtime Database (Spark plan) | 1 GB stored, 10 GB/month download, 100 simultaneous connections. More than enough. |
| Auth | Firebase Auth, Email/Password | Admin only. Visitor mode needs no login. |
| Photos | Cloudinary, unsigned upload preset | Firebase Storage requires the Blaze plan since Oct 2024, so it is not an option. |
| Map | `flutter_map` + `latlong2` + CARTO raster tiles | No API key, no billing. |
| GPS | `geolocator` | Permission, current position, position stream |
| Images | `image_picker` (admin), `cached_network_image` (both) | |
| HTTP | `http` (admin, Cloudinary upload) | |
| Fonts | `google_fonts` (Inter) | Falls back to Roboto if offline on first launch |
| Last mode | `shared_preferences` | Remembers Admin or Visitor between launches |

Full package list (added once by Member B in Phase 0): `flutter_riverpod go_router firebase_core firebase_auth firebase_database flutter_map latlong2 geolocator image_picker http cached_network_image google_fonts shared_preferences`.

Add packages with `flutter pub add <name>` so the latest compatible versions are used.
Do NOT add: freezed, build_runner, json_serializable, riverpod_generator, Firestore,
Firebase Storage, Google Maps, any AR or camera package.

---

## 4. Repository layout (ONE Flutter app, two modes)

```
campus_navigator/                         # package id pk.edu.cui.campusnav
├── docs/CONTRACT.md                      # this file
├── lib/
│   ├── main.dart                         # Firebase init, ProviderScope, App      (Member B, Phase 0)
│   ├── app.dart                          # MaterialApp.router + themes            (Member B, Phase 0)
│   ├── firebase_options.dart             # from flutterfire configure             (Member A, Phase 0)
│   ├── router/
│   │   ├── app_router.dart               # combines both route lists + redirect   (Member B, Phase 0, frozen)
│   │   ├── admin_routes.dart             # List<RouteBase> under /admin           (Member A)
│   │   └── visitor_routes.dart           # List<RouteBase> under /visitor         (Member B)
│   ├── core/                             # shared by both modes
│   │   ├── core.dart                     # barrel export
│   │   ├── config/app_config.dart        # campus center, tiles, Cloudinary names, admin email
│   │   ├── config/app_strings.dart       # ALL shared UI wording
│   │   ├── models/                       # section.dart, campus_location.dart, campus_route.dart, waypoint.dart
│   │   ├── data/campus_repository.dart
│   │   ├── data/core_providers.dart      # shared Riverpod providers
│   │   ├── data/auth_providers.dart      # authStateProvider, isAdminProvider
│   │   ├── data/seed_data.dart           # sample campus (offset based)
│   │   ├── design/tokens.dart            # colors, spacing, radius, motion, type
│   │   ├── design/app_theme.dart         # light + dark ThemeData
│   │   ├── design/section_style.dart     # iconKey -> icon + tint
│   │   ├── geo/geo_utils.dart            # distance, bearing, offset, compass, polyline helpers
│   │   ├── media/cloudinary_url.dart     # transformation helper (read side)
│   │   └── widgets/                      # shared widgets, see section 9
│   └── features/
│       ├── mode/                         # mode_select_screen.dart, mode_switch_button.dart (Member B)
│       ├── admin/                        # everything admin, Member A
│       └── visitor/                      # everything visitor, Member B
└── test/core/                            # geo + direction tests
```

### Modes

- `/` is the **Welcome / mode select** screen (Member B). It introduces the app with a short
  one-time animation (section 9.7) and asks "How are you using Campus Navigator today?" with two
  large cards: "I'm a visitor" (`Icons.explore_rounded`, "Browse sections, search and get
  directions") and "I'm an admin" (`Icons.admin_panel_settings_rounded`, "Manage sections,
  locations and routes").
- Visitor path: `/` -> `/visitor/welcome` (name step) -> `/visitor`.
  The name step asks "What's your name?" with one field (2-40 chars, `textCapitalization.words`,
  `AutofillHints.name`), helper "Shown to the campus admin in the visitor log", FilledButton
  "Continue", TextButton "Continue as guest" (logs the name "Guest"). Never block the core flow.
  The name is saved in `shared_preferences` key `visitor_name`; on the next launch the step is
  prefilled (one tap). Each time Visitor mode is entered, one visit record is written (section 6).
- Remember the last chosen mode with `shared_preferences` key `last_mode` and open it directly on
  the next launch (the welcome screen stays reachable; the animation plays only on the first launch).
- Visitor mode lives under `/visitor/...` and needs no login.
- Admin sees the visitor log at `/admin/visitors` (live list, newest first).
- Admin mode lives under `/admin/...`. Redirect in `app_router.dart`: any `/admin` path except
  `/admin/login` requires `isAdminProvider == true`, otherwise go to `/admin/login`.
- Switching: Visitor home app bar has an icon button `Icons.admin_panel_settings_rounded`
  (tooltip "Admin mode"). Admin dashboard menu has "Switch to visitor mode" and "Sign out".
  Both use `ModeSwitchButton` / `context.go`.
- Visual difference between modes: Admin screens show a small "ADMIN" pill (primaryContainer) in
  the app bar. Everything else (colours, widgets, words) is identical. This is what judges score
  as "both apps consistent".
- Two-phone demo still works: same APK on two phones, one in Admin mode, one in Visitor mode,
  sharing the Realtime Database live.

`lib/core` never imports anything from `features/`. `features/admin` never imports
`features/visitor` and the reverse. They only meet in `router/app_router.dart`.

### File ownership (prevents merge conflicts)

| Path | Owner during build |
|---|---|
| `lib/core/config/`, `models/`, `data/`, `media/`, `lib/firebase_options.dart` | Member A |
| `lib/core/design/`, `widgets/`, `geo/` | Member B |
| `lib/main.dart`, `lib/app.dart`, `lib/router/app_router.dart`, `features/mode/` | Member B (frozen after Phase 0) |
| `lib/router/admin_routes.dart`, `lib/features/admin/**` | Member A |
| `lib/router/visitor_routes.dart`, `lib/features/visitor/**` | Member B |
| `pubspec.yaml` | Both. Add packages only in Phase 0 (full list in section 3). Later additions: tell the other member, pull first, commit alone. |
| `docs/CONTRACT.md` | Both, only by agreement |

If you need a change in a file the other member owns, ask them. Do not edit it yourself.

---

## 5. Firebase and Cloudinary setup (Member A does this in the first 10 minutes)

The order of steps matters. Follow it exactly.

1. Firebase console: create project `campus-navigator-cui`. Spark plan. Analytics off.
2. Build > Authentication > Get started > enable **Email/Password**.
   Users tab > Add user: `admin@campusnav.app` with a strong password. Share it only with the team.
3. Build > Realtime Database > Create database > location **asia-southeast1 (Singapore)** >
   start in **locked mode**. Then paste the rules from section 7 and Publish.
   Create the database BEFORE step 4, otherwise `firebase_options.dart` has no `databaseURL`
   and every read fails.
4. After Member B pushes the scaffold, at the repo root run:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --project=campus-navigator-cui --platforms=android --android-package-name=pk.edu.cui.campusnav
   ```
   Requires `firebase login` once (Firebase CLI). If the CLI fails, register the Android app in
   the console, download `google-services.json` into `android/app/`, and call
   `Firebase.initializeApp()` without options.
5. Cloudinary (free account): Settings > Upload > Upload presets > Add preset:
   name `campusnav_unsigned`, Signing mode **Unsigned**, folder `campus-navigator`,
   allowed formats `jpg,png,webp`, incoming transformation `c_limit,w_1600,q_auto`.
   Put the cloud name and preset name in `app_config.dart`.

Security note: an unsigned preset name inside the APK lets anyone who extracts it upload images
to your Cloudinary account. This is acceptable for a competition prototype. Delete the preset
after the event. Never put the Cloudinary API secret in the app.

### Android settings (both members check this)

In `android/app/src/main/AndroidManifest.xml` (the MAIN manifest, not only debug):
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```
Without INTERNET in the main manifest, the release APK shows a blank map and Firebase fails,
while debug builds still work. This bug is common and only appears at the worst moment.

In `android/app/build.gradle.kts`: `minSdk = 23` (or higher if Flutter's default is higher).
`android:label`: `"Campus Navigator"`. Package id: `pk.edu.cui.campusnav`.

---

## 6. Data model (Realtime Database JSON)

Flat structure. IDs come from `ref.push().key`. Timestamps are `ServerValue.timestamp` (int ms).

```
/sections/{sectionId}
    name        : string   required, 1..40 chars, unique (case-insensitive, checked in admin UI)
    iconKey     : string   one of: lecture | exam | office | lab | library | facility | other
    order       : int      sort order (createdAt ms is fine)
    createdAt   : int
    updatedAt   : int

/locations/{locationId}
    sectionId   : string   required, references /sections key (never store the section name)
    name        : string   required   "Computer Lab 3"
    building    : string   required   "Academic Block C"
    floor       : string?             "Ground", "1st", "2nd"
    room        : string?             "C-003"
    personName  : string?             "Dr. Ahmed Raza" (teacher or person in charge, searchable)
    description : string?             "Entrance is at the back of Block C"
    lat, lng    : double   required
    imageUrl    : string?             Cloudinary secure_url
    createdAt, updatedAt : int

/routes/{locationId}                  key IS the location id, so 0 or 1 route per location
    startName   : string   required   "Main Gate"
    source      : string              "manual" | "gps"
    waypoints   : list     >= 2 items; first = start point, last = destination
        [ { lat: double, lng: double, note: string? } ]
    updatedAt   : int

/visits/{visitId}                     written by Visitor mode, create-only, readable by admin only
    name        : string   required, 1..40 chars ("Guest" if skipped)
    at          : int      ServerValue.timestamp when Visitor mode was entered
    navigations/{pushId}              create-only, one per "Start navigation"
        locationId   : string
        locationName : string         copied so the log survives location deletion
        at           : int
```

### Dart models (in `lib/core/models/`, written by hand)

Every model: `final` fields, `const` constructor, `copyWith`, `Map<String, dynamic> toMap()`,
`factory X.fromMap(String id, Map<dynamic, dynamic> map)`. `fromMap` must be defensive:
RTDB returns `int` for whole numbers, so read doubles as `(map['lat'] as num).toDouble()`.
Lists may arrive as `List` or as `Map` with "0","1" keys; handle both.

| Class | Fields |
|---|---|
| `Section` | `id, name, iconKey, order, createdAt` |
| `CampusLocation` | `id, sectionId, name, building, floor?, room?, personName?, description?, lat, lng, imageUrl?, updatedAt` + getters `LatLng get point`, `String get placeLine` (joins building, floor, room with " · ", skipping empty) |
| `Waypoint` | `lat, lng, note?` + `LatLng get point` |
| `CampusRoute` | `locationId, startName, source, waypoints, updatedAt` + `LatLng get start` |
| `Visit` | `id, name, at (DateTime), navigations (List<VisitNavigation>)` |
| `VisitNavigation` | `locationId, locationName, at (DateTime)` |

Do not name a class `Location` or `Route` (clashes with other libraries).

### Relationships and cascade

- Section 1..n Locations. Location 0..1 Route.
- Delete section: one atomic multi-path `update()` that sets to `null`:
  `sections/{sid}`, every `locations/{lid}` with that sectionId, every `routes/{lid}`.
- Delete location: atomic update nulls `locations/{lid}` and `routes/{lid}`.
- Cloudinary images are not deleted (needs signed API). Acceptable.

---

## 7. Realtime Database rules (paste in console)

Read is granted per node, NOT at the root. In RTDB a `.read: true` at the root cannot be taken
back lower down, so a root read would make the visitor log public.

```json
{
  "rules": {
    ".write": "auth != null && auth.token.email === 'admin@campusnav.app'",
    "sections": {
      ".read": true,
      ".indexOn": ["order"],
      "$id": {
        ".validate": "newData.hasChildren(['name', 'iconKey'])",
        "name": { ".validate": "newData.isString() && newData.val().length > 0 && newData.val().length <= 40" }
      }
    },
    "locations": {
      ".read": true,
      ".indexOn": ["sectionId"],
      "$id": {
        ".validate": "newData.hasChildren(['sectionId', 'name', 'building', 'lat', 'lng'])",
        "lat": { ".validate": "newData.isNumber()" },
        "lng": { ".validate": "newData.isNumber()" }
      }
    },
    "routes": {
      ".read": true,
      "$locationId": {
        ".validate": "newData.hasChildren(['startName', 'waypoints'])"
      }
    },
    "visits": {
      ".read": "auth != null && auth.token.email === 'admin@campusnav.app'",
      ".indexOn": ["at"],
      "$visitId": {
        ".write": "!data.exists()",
        ".validate": "newData.hasChildren(['name', 'at'])",
        "name": { ".validate": "newData.isString() && newData.val().length > 0 && newData.val().length <= 40" },
        "at": { ".validate": "newData.isNumber() && newData.val() <= now" },
        "navigations": {
          "$navId": {
            ".write": "!data.exists()",
            ".validate": "newData.hasChildren(['locationId', 'locationName', 'at'])"
          }
        },
        "$other": { ".validate": false }
      }
    }
  }
}
```
Campus data is public read, admin-only write. Visitors can only CREATE visit records (no edit,
no delete, no read). The admin can read and clear the log (root write rule).
Security note: anyone with the app can add fake visit entries. That is acceptable for a prototype
log; it is not an audit trail.

---

## 8. Shared code contract (`lib/core`)

### 8.1 `app_config.dart` (Member A)

```dart
class AppConfig {
  // TODO(team): replace with the real campus centre. Google Maps > long-press the campus > copy coords.
  // Placeholder is Wah Cantonment town centre.
  static const campusCenter = LatLng(33.7714, 72.7518);
  static const campusName = 'COMSATS University Islamabad, Wah Campus';
  static const defaultZoom = 17.5;
  static const minZoom = 14.0;
  static const maxZoom = 19.0;
  static const offCampusMeters = 2000.0;      // GPS start farther than this falls back to route start
  static const arrivalMeters = 12.0;
  static const walkingSpeedMps = 1.35;        // for ETA
  static const adminEmail = 'admin@campusnav.app';
  static const cloudinaryCloudName = 'YOUR_CLOUD_NAME';
  static const cloudinaryUploadPreset = 'campusnav_unsigned';
  static const tilesLight = 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png';
  static const tilesDark  = 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';
  static const tileSubdomains = ['a', 'b', 'c', 'd'];
  static const defaultStartName = 'Main Gate';
}
```

### 8.2 `CampusRepository` (Member A)

```dart
class CampusRepository {
  CampusRepository(this._db);
  final FirebaseDatabase _db;

  // Read side (both modes)
  Stream<List<Section>> watchSections();               // sorted by order, then name
  Stream<List<CampusLocation>> watchLocations();       // sorted by name
  Stream<Map<String, CampusRoute>> watchRoutes();      // keyed by locationId
  Stream<bool> watchConnected();                       // '.info/connected'

  // Write side (admin only)
  Future<String> createSection({required String name, required String iconKey});
  Future<void> updateSection(Section s);
  Future<void> deleteSectionCascade(String sectionId); // atomic multi-path update
  Future<String> saveLocation(CampusLocation l);       // create if id empty, else update
  Future<void> deleteLocation(String locationId);      // also deletes its route
  Future<void> saveRoute(CampusRoute r);
  Future<void> deleteRoute(String locationId);
  Future<void> seedSampleCampus();                     // writes seed_data in one update()

  // Visitor log
  Future<String> logVisit(String name);                // push to /visits, returns visitId
  Future<void> logNavigation(String visitId, CampusLocation l); // push to /visits/{id}/navigations
  Stream<List<Visit>> watchVisits({int limit = 200});  // admin only, orderByChild('at').limitToLast, newest first
  Future<void> clearVisits();                          // admin only, sets /visits to null
}
```

Initialisation in `lib/main.dart`:
```dart
WidgetsFlutterBinding.ensureInitialized();
await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
FirebaseDatabase.instance.setPersistenceEnabled(true);   // offline cache, before first use
for (final p in ['sections', 'locations', 'routes']) {
  FirebaseDatabase.instance.ref(p).keepSynced(true);   // NOT the root: visitors cannot read /visits
}
runApp(const ProviderScope(child: App()));
```

### 8.3 `core_providers.dart` (Member A)

```
campusRepositoryProvider        Provider<CampusRepository>
sectionsProvider                StreamProvider<List<Section>>
locationsProvider               StreamProvider<List<CampusLocation>>
routesProvider                  StreamProvider<Map<String, CampusRoute>>
connectedProvider               StreamProvider<bool>
sectionByIdProvider             Provider.family<Section?, String>
locationByIdProvider            Provider.family<CampusLocation?, String>
locationsBySectionProvider      Provider.family<AsyncValue<List<CampusLocation>>, String>
locationCountsProvider          Provider<Map<String, int>>     // sectionId -> count
routeForLocationProvider        Provider.family<CampusRoute?, String>
visitsProvider                  StreamProvider<List<Visit>>    // watch only from admin screens
```
Visitor session state lives in `features/mode/visitor_session.dart` (Member B):
`visitorSessionProvider` (`Notifier<VisitorSession?>` holding `name` and `visitId`).
`start(name)` saves the name to `shared_preferences` and calls `logVisit`. `logNavigation` is
called by the navigation screen; logging failures are swallowed (never block navigation).
Rule: widgets watch providers and call repository or notifier methods. Widgets never touch
`FirebaseDatabase` directly.

`auth_providers.dart` (Member A, needed by Member B's router):
```
authStateProvider               StreamProvider<User?>      // FirebaseAuth.instance.authStateChanges()
isAdminProvider                 Provider<bool>             // user != null && user.email == AppConfig.adminEmail
authRefreshListenableProvider   Provider<Listenable>       // ChangeNotifier that notifies on authStateChanges, for GoRouter.refreshListenable
```

`app_router.dart` contract (Member B writes it, Member A only fills `adminRoutes`):
```dart
final appRouterProvider = Provider<GoRouter>((ref) => GoRouter(
  initialLocation: '/',
  refreshListenable: ref.watch(authRefreshListenableProvider),
  redirect: (context, state) {
    final path = state.matchedLocation;
    final isAdmin = ref.read(isAdminProvider);
    if (path.startsWith('/admin') && path != '/admin/login' && !isAdmin) return '/admin/login';
    if (path == '/admin/login' && isAdmin) return '/admin';
    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (_, __) => const ModeSelectScreen()),
    ...adminRoutes,    // from admin_routes.dart, every path starts with /admin
    ...visitorRoutes,  // from visitor_routes.dart, every path starts with /visitor
  ],
));
```

### 8.4 `seed_data.dart` (Member A)

Seed is defined in METRES offset from `AppConfig.campusCenter`, so it looks right wherever the
centre is set. Convert with `GeoUtils.offset(center, eastMeters, northMeters)`.
Start point for every route: **Main Gate** at offset (0, -180).

| Section (iconKey) | Location | Building / Floor / Room | Person | Offset (E, N) m | Route waypoints after Main Gate |
|---|---|---|---|---|---|
| Lecture Rooms (lecture) | Room A-101 | Academic Block A / Ground / A-101 | | (-60, 40) | (0,-60) · (-60,-60) note "Turn left at the fountain" · dest |
| Lecture Rooms | Room B-204 | Academic Block B / 2nd / B-204 | | (70, 60) | (0,-60) · (70,-60) · dest note "Take the main stairs to the 2nd floor" |
| Examination Halls (exam) | Main Examination Hall | Admin Block / Ground / | | (-120, -40) | (0,-60) · (-120,-60) · dest |
| Examination Halls | Exam Hall 2 | Academic Block C / 1st / C-110 | | (120, 140) | none (shows direct path fallback) |
| Teachers' Offices (office) | HoD Computer Science Office | Academic Block B / 1st / B-115 | Head of Department (CS) | (80, 70) | (0,-60) · (80,-60) · dest note "Office is at the end of the 1st floor corridor" |
| Teachers' Offices | Faculty Office A-112 | Academic Block A / 1st / A-112 | Dr. Ahmed Raza | (-50, 55) | none |
| Labs (lab) | Computer Lab 3 | Academic Block C / Ground / C-003 | | (110, 120) | (0,-60) · (110,-60) · dest note "Lab entrance is at the back of Block C" |
| Labs | Electronics Lab | Academic Block A / Ground / A-010 | | (-80, 20) | none |

4 sections x 2 locations, 4 with routes. "Facilities" is created live during the demo.
Descriptions: one short practical sentence each ("Next to the stairs, left corridor").

### 8.5 `geo_utils.dart` (Member B)

Pure functions, no Flutter imports except `latlong2`:
```
double distanceMeters(LatLng a, LatLng b)          // haversine or Distance() from latlong2
double bearingDegrees(LatLng a, LatLng b)          // 0..360
double turnAngle(double inBearing, double outBearing) // normalised -180..180, + = right
String compassName(double bearing)                 // "north", "north-east", ...
LatLng offset(LatLng origin, double eastM, double northM)
double polylineLength(List<LatLng> pts)
({double alongMeters, double offsetMeters, int segmentIndex, LatLng snapped})
    projectOnPolyline(LatLng p, List<LatLng> pts)  // local equirectangular projection
LatLng pointAtDistance(List<LatLng> pts, double meters)
String formatDistance(double m)                    // "85 m", "1.2 km"
String formatEta(double m)                         // "3 min walk", "< 1 min walk"
```

### 8.6 `cloudinary_url.dart` (Member A)

```dart
/// Inserts a transformation after '/upload/'. Returns url unchanged if it is not Cloudinary.
String cloudinaryTransform(String url, {required int w, required int h})
    => url.replaceFirst('/upload/', '/upload/c_fill,w_$w,h_$h,g_auto,q_auto,f_auto/');
```
Use 800x450 for detail headers and 160x160 for list thumbnails (request at 2x pixel density).

---

## 9. Design system: "Wayfinder"

Concept: real campus wayfinding signage. Calm neutral surfaces, one strong blue for action and
the route line, one signal amber reserved ONLY for the destination. Sections are colour-coded like
signboards, and the same colour and icon appear everywhere a section appears. Swiss minimal: flat
cards with 1 px outlines, clear hierarchy, no decoration that carries no meaning.

### 9.1 Tokens (`design/tokens.dart`, Member B writes exactly this)

```dart
import 'package:flutter/material.dart';

abstract final class WfColors {
  // Light
  static const ink = Color(0xFF0F172A);          // primary text   (17.8:1 on white)
  static const inkMuted = Color(0xFF475569);     // secondary text (7.5:1 on white)
  static const background = Color(0xFFF6F7F9);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFEEF1F5);
  static const outline = Color(0xFFDDE2EA);
  static const primary = Color(0xFF1D4ED8);      // action + route line (6.7:1 with white text)
  static const primaryContainer = Color(0xFFDBE6FF);
  static const onPrimaryContainer = Color(0xFF0B2A7A);
  static const destination = Color(0xFFF59E0B);  // ONLY destination pin and arrival accents, ink text on top
  static const start = Color(0xFF059669);        // start pin, "Route ready"
  static const success = Color(0xFF047857);
  static const warning = Color(0xFFB45309);
  static const danger = Color(0xFFDC2626);
  // Dark
  static const inkDark = Color(0xFFE6EAF2);
  static const inkMutedDark = Color(0xFF9AA6B8);
  static const backgroundDark = Color(0xFF0B1220);
  static const surfaceDark = Color(0xFF111A2B);
  static const surfaceMutedDark = Color(0xFF1A2538);
  static const outlineDark = Color(0xFF273449);
  static const primaryDark = Color(0xFF7AA2FF);
  static const primaryContainerDark = Color(0xFF1B2E5C);
}

abstract final class WfSpace {   // 4 dp rhythm
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, xxl = 32.0, xxxl = 40.0;
  static const gutter = 16.0;    // screen horizontal padding
}

abstract final class WfRadius {
  static const sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, pill = 999.0;
}

abstract final class WfSize {
  static const touch = 48.0;          // min touch target
  static const iconSm = 16.0, icon = 24.0, iconTile = 44.0, thumb = 48.0;
}

abstract final class WfMotion {
  static const press = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 200);
  static const enter = Duration(milliseconds: 280);
  static const exit = Duration(milliseconds: 160);   // exits faster than enters
  static const enterCurve = Curves.easeOutCubic;
  static const exitCurve = Curves.easeInCubic;
  /// Use everywhere: returns Duration.zero when the OS asks for reduced motion.
  static Duration of(BuildContext c, Duration d) =>
      MediaQuery.disableAnimationsOf(c) ? Duration.zero : d;
}

/// Section colour coding (signage). Same everywhere: grid, list, badges, markers.
class SectionTint {
  const SectionTint(this.bg, this.fg, this.bgDark, this.fgDark);
  final Color bg, fg, bgDark, fgDark;
}
```

### 9.2 Section styles (`design/section_style.dart`, Member B)

| iconKey | Label suggestion | Icon (Material Rounded) | bg / fg (light) | bg / fg (dark) |
|---|---|---|---|---|
| lecture | Lecture Rooms | `Icons.co_present_rounded` | `#DBEAFE` / `#1D4ED8` | `#1B2E5C` / `#9CC0FF` |
| exam | Examination Halls | `Icons.assignment_rounded` | `#EDE9FE` / `#6D28D9` | `#2E2257` / `#C4B5FD` |
| office | Teachers' Offices | `Icons.badge_rounded` | `#CCFBF1` / `#0F766E` | `#123B38` / `#5EEAD4` |
| lab | Labs | `Icons.science_rounded` | `#FEF3C7` / `#B45309` | `#3D2E10` / `#FCD34D` |
| library | Library | `Icons.local_library_rounded` | `#E0E7FF` / `#4338CA` | `#232A5C` / `#A5B4FC` |
| facility | Facilities | `Icons.storefront_rounded` | `#FFE4E6` / `#BE123C` | `#4A1D2A` / `#FDA4AF` |
| other | Other | `Icons.place_rounded` | `#E2E8F0` / `#334155` | `#253043` / `#CBD5E1` |

API: `SectionStyle.of(String iconKey)` returns `{IconData icon, SectionTint tint}`; unknown keys map to `other`.
Use only Material **Rounded** icons in both modes. No emoji anywhere. No other icon package.

### 9.3 Typography (Inter via `google_fonts`, set in `app_theme.dart`)

| Role (TextTheme slot) | Size / line height | Weight | Use |
|---|---|---|---|
| headlineSmall | 26 / 32, letterSpacing -0.4 | 700 | Screen titles on home |
| titleLarge | 20 / 26 | 600 | App bar titles, detail name |
| titleMedium | 16 / 22 | 600 | Card and tile titles |
| bodyLarge | 16 / 24 | 400 | Body, descriptions |
| bodyMedium | 14 / 20 | 400 | Secondary lines (inkMuted) |
| labelLarge | 15 / 20 | 600 | Buttons |
| labelSmall (signage) | 11 / 14, letterSpacing 0.8, UPPERCASE | 700 | SectionBadge only |

Distances, counts and ETA use `FontFeature.tabularFigures()` so numbers do not jump.
Sentence case for every label and button ("Start navigation", not "Start Navigation").

### 9.4 Theme rules (`app_theme.dart` exports `AppTheme.light()` and `AppTheme.dark()`)

- `ColorScheme` built from tokens (not `fromSeed`), `useMaterial3: true`.
- Scaffold background = `background`. Cards: `surface`, elevation 0, 1 px `outline` border, radius `lg`.
- AppBar: background = `background`, no elevation, `scrolledUnderElevation: 0`, transparent status bar,
  dark icons in light mode, light icons in dark mode (edge-to-edge is default on new Android).
- FilledButton: height 52, radius `md`, full width in bottom bars. OutlinedButton same height.
- Inputs: filled with `surfaceMuted`, radius `md`, no visible border until focus (2 px primary), label
  always visible above the field (never placeholder-only), error text under the field.
- Chips: radius `pill`. SnackBar: floating, radius `md`, ink background.
- BottomSheet: radius `xl` top corners, drag handle visible.
- Both modes: `themeMode: ThemeMode.system`.

### 9.5 Shared widgets (`lib/core/widgets/`, Member B)

Both modes MUST use these. The admin mode only adds actions (menus, FAB, swipe) around them.

| Widget | Spec |
|---|---|
| `SectionBadge(section)` | Pill, tint bg, 14 dp icon + UPPERCASE labelSmall in tint fg. Height 24. |
| `SectionCard(section, count, {onTap, trailing})` | Card: 44 dp rounded-square icon tile (tint), name (titleMedium, 2 lines max, ellipsis), "N locations" (bodyMedium, tabular). Optional `trailing` slot for admin menu. Works in a 2-column grid AND as a full-width row (`dense` flag). |
| `LocationTile(location, section, {onTap, trailing, showSection})` | Leading 48 dp: photo thumb (Cloudinary 160x160, radius sm) or tinted icon tile. Title name (1 line, ellipsis). Subtitle `placeLine` (1 line). If `personName` present, second subtitle line with `Icons.person_rounded`. Optional SectionBadge (search results). Min height 72. `Hero` tag `loc-img-{id}` on the leading visual. |
| `InfoRow(icon, label, value)` | Detail rows. Label bodyMedium inkMuted, value bodyLarge ink. Hidden when value empty. |
| `EmptyState(icon, title, message, {actionLabel, onAction})` | Centered, 64 dp circle with surfaceMuted bg, title titleMedium, message bodyMedium max 2-3 lines, optional FilledButton.tonal. |
| `ErrorView(message, onRetry)` | Same layout as EmptyState with `Icons.cloud_off_rounded`, "Try again" button. |
| `SkeletonList(count)` / `SkeletonGrid(count)` | Static surfaceMuted blocks with a 1.2 s opacity pulse (0.5 to 1.0). No shimmer package. Disabled under reduced motion. |
| `ConfirmDialog.show(context, {title, message, confirmLabel, destructive})` | Returns `Future<bool>`. Destructive confirm uses danger colour. Message states the consequence. |
| `OfflineBanner()` | Watches `connectedProvider`. When false: 36 dp strip, warning colour, `Icons.wifi_off_rounded`, "Offline. Showing saved data." Animates height with `WfMotion.base`. |
| `CampusMap({center, zoom, children, interactive, onTap, controller})` | `FlutterMap` with CARTO light or dark tiles by brightness, `userAgentPackageName: 'pk.edu.cui.campusnav'`, `subdomains`, `retinaMode: RetinaMode.isHighDensity(context)`, min/max zoom from config, `RichAttributionWidget` with "© OpenStreetMap contributors" and "© CARTO". `interactive: false` disables gestures (mini maps). |
| `DestinationPin()` | 40 dp amber teardrop or circle with ink `Icons.flag_rounded`, white 2 dp ring, soft shadow. Anchor at bottom centre. |
| `StartPin()` | 20 dp green circle, white 3 dp ring. |
| `UserDot(heading)` | 18 dp primary circle, white 3 dp ring, 15% primary halo 44 dp, small heading wedge rotated by `heading`. |
| `WaypointMarker(index)` | 26 dp white circle, 2 dp primary border, index number labelSmall. Admin only uses it, but it lives here. |
| `routePolyline(points, {traveled})` | Helper returning `Polyline`: strokeWidth 6, color primary, borderStrokeWidth 2, borderColor white (casing look). Traveled part: same width, `outline` colour. |

### 9.6 Wording (`app_strings.dart`, Member A)

One file, used by both modes. The judges check that labels are consistent.

```
appName          = 'Campus Navigator'
adminMode        = 'Admin mode'      visitorMode = 'Visitor mode'
section          = 'Section'            sections = 'Sections'
location         = 'Location'           locations = 'Locations'
route            = 'Route'
building         = 'Building'           floor = 'Floor'          room = 'Room'
personInCharge   = 'Person in charge'   description = 'Description'
startPoint       = 'Start point'        mainGate = 'Main Gate'
myLocation       = 'My current location'
startNavigation  = 'Start navigation'   directions = 'Directions'
routeReady       = 'Route ready'        noRoute = 'No route yet'
directPathNote   = 'No recorded route. Showing the direct path.'
arrived          = 'You have arrived'
offline          = 'Offline. Showing saved data.'
welcomeTitle     = 'Find any room, office or lab on campus'
modeQuestion     = 'How are you using Campus Navigator today?'
iAmVisitor       = "I'm a visitor"      iAmAdmin = "I'm an admin"
askName          = "What's your name?"  nameHelper = 'Shown to the campus admin in the visitor log'
continueLabel    = 'Continue'           continueAsGuest = 'Continue as guest'   guest = 'Guest'
greeting(name)   => 'Hi, $name'
visitors         = 'Visitors'           visitorsToday(n) => n == 1 ? '1 visitor today' : '$n visitors today'
noVisitors       = 'No visitors yet'
locationsCount(n) => n == 1 ? '1 location' : '$n locations'
noLocationsIn(section) => 'No locations in $section yet.'
noResultsFor(q) => 'No results for "$q"'
```

### 9.7 Motion (Flutter translation of the animate / ui-ux-pro-max rules)

Animate only where motion explains something. Everything goes through `WfMotion.of(context, ...)`.

| Where | Motion | Why |
|---|---|---|
| Welcome screen, first launch only | (1) A dashed route line draws from a green start dot to an amber destination pin (`CustomPainter` + `PathMetric.extractPath`, 900 ms, easeInOutCubic). (2) Then wordmark and title fade + rise 12 dp (280 ms). (3) Then the two mode cards fade + rise, 60 ms apart. Total under 1.6 s, plays once, never loops. Later launches and reduced motion: show the final state instantly. | Introduces the product in one image: from start to destination |
| Mode card press | Scale 0.98 on press (`AnimatedScale`, 120 ms) + ripple | Tactile feedback |
| Name step | Field autofocuses; keyboard pushes the Continue button up (no animation added) | Speed |
| Tile or card to details | `Hero` on the leading image or icon tile | Spatial continuity |
| Navigation step change | `AnimatedSwitcher` fade + 8 dp slide up, `WfMotion.base` | Signals a new instruction |
| Arrival card | Fade + scale 0.96 to 1.0, `WfMotion.enter`, `HapticFeedback.mediumImpact()` | Celebrates the goal |
| Offline banner, validation errors | `AnimatedSize` / `AnimatedOpacity`, `WfMotion.base` | State change |
| Buttons, tiles | Default ink ripple only | Press feedback within 120 ms |
| Save success | `HapticFeedback.lightImpact()` + SnackBar | Confirmation |

Do NOT animate: list item entrances on every rebuild, staggered grids, search results while
typing, page transitions beyond the platform default, anything looping except skeleton pulse.

### 9.8 Mobile-native quality rules (both modes)

- `SafeArea` on every screen. Bottom action bars include the bottom inset.
- Touch targets at least 48 x 48 dp, including icon buttons (`IconButton` default is fine).
- Test at width 360 dp and text scale 1.3: no overflow stripes. Use `maxLines` + `ellipsis`,
  never fixed heights for text containers. Use `Wrap` instead of `Row` for chip groups.
- Keyboard: forms scroll so the focused field stays visible; `textInputAction: next`;
  login uses `autofillHints` and allows paste.
- Back: forms with unsaved changes use `PopScope` and ask "Discard changes?".
- Every list: `ListView.builder` / `GridView.builder`, `ValueKey(item.id)` on items.
- Every async screen handles loading (skeleton), error (ErrorView with retry), empty (EmptyState).
- Every delete goes through `ConfirmDialog`. Every save shows a SnackBar.
- Swipe actions always have a visible menu alternative.
- Dark mode works (tokens + dark map tiles). Check it once before the demo.

### 9.9 Anti-slop rules (reject any AI output that does these)

- No gradients, glassmorphism, neon glows, or purple-blue "AI" hero banners.
- No emoji as icons. No mixed icon families. No random colours outside tokens.
- No "Welcome to Campus Navigator!" marketing hero. The visitor home leads with search and sections.
- No heavy shadows on list cards. Shadows only on floating map overlays.
- No placeholder-only form labels. No grey-on-grey low-contrast text.
- No lorem ipsum. Seed and empty-state copy must be real and specific.
- Amber is ONLY for the destination. Blue is ONLY for actions and the route.

---

## 10. Timeline (120 minutes, two builders)

| Min | Member A (Admin mode) | Member B (Visitor mode) |
|---|---|---|
| 0-5 | Firebase console + Cloudinary (section 5, steps 1-3, 5) | `flutter create --org pk.edu.cui.campusnav --project-name campusnav --platforms android campus_navigator`, add ALL packages from section 3 + `shared_preferences`, create the folder tree from section 4 with empty stubs, push |
| 5-25 | Pull. `flutterfire configure`, push `firebase_options.dart`. Core: config, strings, models, repository, providers, auth providers, seed, cloudinary_url. Push. | `main.dart`, `app.dart`, `app_router.dart` (with empty `adminRoutes` / `visitorRoutes` lists), mode select screen. Core: tokens, theme, section_style, all shared widgets, geo_utils. Push. |
| 25 | **Checkpoint (5 min):** both pull, app runs, mode select works, theme visible, sections stream works after "Load sample campus". Contract frozen. | |
| 30-90 | Admin features (see admin prompt) | Visitor features (see visitor prompt) |
| 90-105 | **Integration on two real phones:** one in Admin mode, one in Visitor mode, admin edits, visitor updates live. Then switch modes on one phone. Fix bugs only, no new features. | |
| 105-115 | `flutter build apk --release` (one APK). Install on both phones + a backup phone. | |
| 115-120 | Rehearse the demo script (section 11) twice. | |

If a third member exists: they own the Firebase console, Cloudinary, collecting real campus
coordinates (campus centre + Main Gate), testing on phones from minute 30, the demo script,
and a 1-page "How it works" sheet for judge questions.

Priority if time runs short (never skip a level):
P0 CRUD + browse + search + details + map with route and steps.
P1 simulated walk + arrival + photos + live two-phone sync + welcome animation + name step + visitor log.
P2 GPS route recording, dark mode check, stats row, polish.

---

## 11. Demo script (5 minutes)

Best: the same APK on two phones side by side, phone 1 in Admin mode, phone 2 in Visitor mode.
Fallback: one phone, switch modes with the app bar button between steps.

1. Phone 1: open the app, choose Admin, log in. Show the dashboard with the seeded 4 sections.
2. Phone 2: open the app, the welcome animation plays, choose "I'm a visitor", type a judge's name
   (ask them!), Continue. **Phone 1, Admin > Visitors: the name appears instantly with the time.**
2b. Admin: create section "Facilities" (icon facility). **Visitor phone shows it instantly.**
3. Admin: add location "Main Cafeteria" in Facilities: building, floor, description, person in charge,
   photo from gallery, pick the point on the map. Save.
4. Admin: open its route editor, tap 3 waypoints from Main Gate, add a note "Turn right after the library", save.
5. Visitor: open Facilities > Main Cafeteria. Show details (photo, info, mini map, "Route ready").
6. Visitor: Start navigation > start point Main Gate > Simulate walk on > Start.
   Marker moves along the blue route, steps change, remaining distance falls, arrival card appears.
   Phone 1, Admin > Visitors: the judge's entry now shows "navigated to Main Cafeteria".
7. Visitor: search "Ahmed" (teacher) and then "xyz" (no-results message).
8. Admin: delete a test section. Show the confirm dialog that states how many locations go with it.
9. Optional: turn on airplane mode on the visitor phone. Offline banner appears, data still shows.

Each member explains their own layer if asked: A explains data, Firebase rules and cascade;
B explains design system, navigation engine and step builder.
