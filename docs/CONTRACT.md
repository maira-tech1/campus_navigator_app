# Campus Navigator: Shared Contract (both members, both AI tools)

Both AI tools must read this file before writing code. It is the single source of truth for
architecture, data, design and wording. Nobody changes it after the 25-minute checkpoint without
telling the other member.

> **Repo-specific overrides (these win over anything below):**
> - Firebase project is **`nav-app-03`** (not `campus-navigator-cui`). Realtime Database URL:
>   `https://nav-app-03-default-rtdb.asia-southeast1.firebasedatabase.app` (already in `lib/firebase_options.dart`).
> - Android package / applicationId stays **`com.example.test_app`** because that is the app registered
>   in `nav-app-03` (`google-services.json`). Use it for `userAgentPackageName` too.
> - Dart package name is `campusnav` (imports are `package:campusnav/...`).
> - Admin email: `AppConfig.adminEmail` (set to the admin user created in the Firebase console).

### Product guidelines (from the brief; every screen must satisfy these)
1. Use the same visual style, colors and terminology across both modes.
2. Keep section browsing, location details and navigation easy to understand.
3. Show a useful message when a section has no locations or a search has no results.
4. Ask for confirmation before deleting a section or location.
5. Ensure text and controls fit common phone screen sizes.

---

## 1. Strategy

**One Flutter app with two modes**: Admin and Visitor, chosen on a launch screen. Both modes
share one `lib/core` layer (models, repository, theme, widgets, map), so they are consistent by
construction. Data lives in **Firebase Realtime Database**, so the same APK on two phones syncs
live. Navigation is map-based with a drawn route, turn-by-turn steps, a moving user marker (GPS or
simulated walk) and an arrival card. Photos use **Cloudinary** (Firebase Storage needs Blaze).

## 2. Judging criteria mapped to features

| Criteria (marks) | What wins the marks | Owner |
|---|---|---|
| Admin section and location management (20) | Section create, rename, delete with cascade warning. Location add, edit, delete, move. Map picker. Photo upload. | Admin |
| User browsing and search (20) | Section grid with counts, locations under the correct section, search by name, teacher, room, building, section. Live updates. | Visitor |
| Details and navigation (25) | Details screen with photo, info rows, mini map. Navigation map with route line, pins, step card, remaining distance, ETA, simulated walk, arrival card. | Visitor (+ Admin route editor) |
| UI and UX (20) | One design system in `lib/core`, same widgets and words in both modes, empty/loading/error/offline states, confirm dialogs, fits 360 dp phones, dark mode. | Both |
| Visitor log (bonus) | Name step on entry, admin sees "Ali, 2 min ago, navigated to Computer Lab 3" live. | Both |
| Reliability and demo (15) | Seeded sample campus, no crashes on denied permissions, offline cache, two-phone demo, release APK. | Both |

Camera or AR guidance earns no marks. Do not build it.

## 3. Stack (all free)

| Concern | Choice |
|---|---|
| Framework | Flutter stable, Dart 3, Material 3, Android target |
| State | `flutter_riverpod` v3, hand-written providers, no codegen (`StreamProvider`, `Provider.family`, `Notifier`) |
| Navigation | `go_router`: `/` mode select, `/admin/...`, `/visitor/...` |
| Database | Firebase Realtime Database (Spark) |
| Auth | Firebase Auth Email/Password, admin only |
| Photos | Cloudinary unsigned upload preset |
| Map | `flutter_map` + `latlong2` + CARTO raster tiles (no key) |
| GPS | `geolocator` |
| Images | `image_picker` (admin), `cached_network_image` (both) |
| HTTP | `http` (Cloudinary upload) |
| Fonts | `google_fonts` (Inter) |
| Last mode | `shared_preferences` |

Do NOT add: freezed, build_runner, json_serializable, riverpod_generator, Firestore, Firebase
Storage, Google Maps, any AR or camera package.

## 4. Repository layout

```
lib/
â”œâ”€â”€ main.dart                         # Firebase init, ProviderScope, App      (Member B)
â”œâ”€â”€ app.dart                          # MaterialApp.router + themes            (Member B)
â”œâ”€â”€ firebase_options.dart             # flutterfire                            (Member A)
â”œâ”€â”€ router/
â”‚   â”œâ”€â”€ app_router.dart               # combines route lists + redirect        (Member B, frozen)
â”‚   â”œâ”€â”€ admin_routes.dart             # List<RouteBase> under /admin           (Member A)
â”‚   â””â”€â”€ visitor_routes.dart           # List<RouteBase> under /visitor         (Member B)
â”œâ”€â”€ core/
â”‚   â”œâ”€â”€ core.dart                     # barrel export
â”‚   â”œâ”€â”€ config/app_config.dart        # campus centre, tiles, Cloudinary, admin email
â”‚   â”œâ”€â”€ config/app_strings.dart       # ALL shared UI wording
â”‚   â”œâ”€â”€ models/                       # section.dart, campus_location.dart, campus_route.dart, waypoint.dart, visit.dart
â”‚   â”œâ”€â”€ data/campus_repository.dart
â”‚   â”œâ”€â”€ data/core_providers.dart
â”‚   â”œâ”€â”€ data/auth_providers.dart
â”‚   â”œâ”€â”€ data/seed_data.dart
â”‚   â”œâ”€â”€ design/tokens.dart
â”‚   â”œâ”€â”€ design/app_theme.dart
â”‚   â”œâ”€â”€ design/section_style.dart
â”‚   â”œâ”€â”€ geo/geo_utils.dart
â”‚   â”œâ”€â”€ media/cloudinary_url.dart
â”‚   â””â”€â”€ widgets/
â””â”€â”€ features/
    â”œâ”€â”€ mode/                         # mode_select_screen, mode_switch_button, visitor_session, visitor_name_screen (Member B)
    â”œâ”€â”€ admin/                        # Member A
    â””â”€â”€ visitor/                      # Member B
test/core/                            # geo + direction tests
```

### Modes
- `/` Welcome / mode select: short one-time animation (9.7), question "How are you using Campus
  Navigator today?", two large cards: "I'm a visitor" (`Icons.explore_rounded`, "Browse sections,
  search and get directions") and "I'm an admin" (`Icons.admin_panel_settings_rounded`, "Manage
  sections, locations and routes").
- Visitor path: `/` -> `/visitor/welcome` (name step) -> `/visitor`. Name step: "What's your name?",
  one field (2-40 chars, words capitalisation, `AutofillHints.name`), helper "Shown to the campus
  admin in the visitor log", FilledButton "Continue", TextButton "Continue as guest" (logs "Guest").
  Saved in `shared_preferences` key `visitor_name`, prefilled next time. One visit record per entry.
- Remember last mode with key `last_mode`; animation plays only on first launch (`intro_seen`).
- Admin under `/admin/...`: any path except `/admin/login` requires `isAdminProvider`.
- Visitor log at `/admin/visitors`.
- Switching: Visitor home app bar `Icons.admin_panel_settings_rounded` (tooltip "Admin mode").
  Admin menu "Switch to visitor mode" and "Sign out".
- Only visual difference: admin screens show a small "ADMIN" pill (primaryContainer) in the app bar.

`lib/core` never imports `features/`. `features/admin` and `features/visitor` never import each other.

### File ownership
| Path | Owner |
|---|---|
| `lib/core/config/`, `models/`, `data/`, `media/`, `lib/firebase_options.dart` | Member A |
| `lib/core/design/`, `widgets/`, `geo/` | Member B |
| `lib/main.dart`, `lib/app.dart`, `lib/router/app_router.dart`, `features/mode/` | Member B (frozen after Phase 0) |
| `lib/router/admin_routes.dart`, `lib/features/admin/**` | Member A |
| `lib/router/visitor_routes.dart`, `lib/features/visitor/**` | Member B |
| `pubspec.yaml`, `docs/CONTRACT.md` | Both, by agreement only |

## 5. Firebase and Cloudinary

- Realtime Database created in asia-southeast1; paste rules from section 7.
- Auth: Email/Password enabled, one admin user.
- Cloudinary cloud `drmq6kiqn`, preset `nav_app`, Unsigned, folder `campus-navigator`, formats `jpg,png,webp`,
  incoming transformation `c_limit,w_1600,q_auto`. Never put the API secret in the app.
- Main manifest has INTERNET + FINE + COARSE location. `minSdk >= 23`. Label "Campus Navigator".

## 6. Data model (Realtime Database JSON)

Flat. IDs from `ref.push().key`. Timestamps `ServerValue.timestamp` (int ms).

```
/sections/{sectionId}
    name: string (1..40, unique case-insensitive), iconKey: lecture|exam|office|lab|library|facility|other,
    order: int, createdAt: int, updatedAt: int
/locations/{locationId}
    sectionId: string, name: string, building: string, floor?: string, room?: string,
    personName?: string, description?: string, lat: double, lng: double, imageUrl?: string,
    createdAt: int, updatedAt: int
/routes/{locationId}
    startName: string, source: "manual"|"gps", waypoints: [ {lat, lng, note?} ] (>= 2), updatedAt: int
/visits/{visitId}
    name: string (1..40), at: int,
    navigations/{pushId}: { locationId, locationName, at }
```

### Dart models (hand-written)
Every model: `final` fields, `const` constructor, `copyWith`, `toMap()`,
`factory X.fromMap(String id, Map<dynamic, dynamic> map)` that is defensive (`(map['lat'] as num).toDouble()`,
lists may arrive as `List` or as `Map` with "0","1" keys).

| Class | Fields |
|---|---|
| `Section` | `id, name, iconKey, order, createdAt` |
| `CampusLocation` | `id, sectionId, name, building, floor?, room?, personName?, description?, lat, lng, imageUrl?, updatedAt` + `LatLng get point`, `String get placeLine` (building Â· floor Â· room, skipping empty) |
| `Waypoint` | `lat, lng, note?` + `LatLng get point` |
| `CampusRoute` | `locationId, startName, source, waypoints, updatedAt` + `LatLng get start` |
| `Visit` | `id, name, at (DateTime), navigations (List<VisitNavigation>)` |
| `VisitNavigation` | `locationId, locationName, at (DateTime)` |

Never name a class `Location` or `Route`.

Cascade: delete section = one multi-path `update()` nulling `sections/{sid}`, each `locations/{lid}` in it,
each `routes/{lid}`. Delete location nulls `locations/{lid}` and `routes/{lid}`.

## 7. Realtime Database rules

```json
{
  "rules": {
    ".write": "auth != null && auth.token.email === 'ADMIN_EMAIL'",
    "sections": {
      ".read": true, ".indexOn": ["order"],
      "$id": {
        ".validate": "newData.hasChildren(['name', 'iconKey'])",
        "name": { ".validate": "newData.isString() && newData.val().length > 0 && newData.val().length <= 40" }
      }
    },
    "locations": {
      ".read": true, ".indexOn": ["sectionId"],
      "$id": {
        ".validate": "newData.hasChildren(['sectionId', 'name', 'building', 'lat', 'lng'])",
        "lat": { ".validate": "newData.isNumber()" },
        "lng": { ".validate": "newData.isNumber()" }
      }
    },
    "routes": {
      ".read": true,
      "$locationId": { ".validate": "newData.hasChildren(['startName', 'waypoints'])" }
    },
    "visits": {
      ".read": "auth != null && auth.token.email === 'ADMIN_EMAIL'",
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
Replace `ADMIN_EMAIL` with the real admin email. Read is per node, never at the root.

## 8. Shared code contract (`lib/core`)

### 8.1 `AppConfig`
```dart
class AppConfig {
  static const campusCenter = LatLng(33.7714, 72.7518); // TODO(team): real campus centre
  static const campusName = 'COMSATS University Islamabad, Wah Campus';
  static const defaultZoom = 17.5, minZoom = 14.0, maxZoom = 19.0;
  static const offCampusMeters = 2000.0;
  static const arrivalMeters = 12.0;
  static const walkingSpeedMps = 1.35;
  static const adminEmail = 'admin@campusnav.app';
  static const cloudinaryCloudName = 'drmq6kiqn';
  static const cloudinaryUploadPreset = 'nav_app';
  static const tilesLight = 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png';
  static const tilesDark  = 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';
  static const tileSubdomains = ['a', 'b', 'c', 'd'];
  static const defaultStartName = 'Main Gate';
  static const packageId = 'com.example.test_app';
}
```

### 8.2 `CampusRepository`
```dart
class CampusRepository {
  CampusRepository(this._db);
  final FirebaseDatabase _db;
  Stream<List<Section>> watchSections();               // sorted by order, then name
  Stream<List<CampusLocation>> watchLocations();       // sorted by name
  Stream<Map<String, CampusRoute>> watchRoutes();      // keyed by locationId
  Stream<bool> watchConnected();                       // '.info/connected'
  Future<String> createSection({required String name, required String iconKey});
  Future<void> updateSection(Section s);
  Future<void> deleteSectionCascade(String sectionId);
  Future<String> saveLocation(CampusLocation l);       // create if id empty, else update
  Future<void> deleteLocation(String locationId);
  Future<void> saveRoute(CampusRoute r);
  Future<void> deleteRoute(String locationId);
  Future<void> seedSampleCampus();
  Future<String> logVisit(String name);
  Future<void> logNavigation(String visitId, CampusLocation l);
  Stream<List<Visit>> watchVisits({int limit = 200});  // newest first
  Future<void> clearVisits();
}
```
`main.dart`: `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`, then
`FirebaseDatabase.instance.setPersistenceEnabled(true)`, then `keepSynced(true)` on `sections`,
`locations`, `routes` only.

### 8.3 Providers
```
campusRepositoryProvider        Provider<CampusRepository>
sectionsProvider                StreamProvider<List<Section>>
locationsProvider               StreamProvider<List<CampusLocation>>
routesProvider                  StreamProvider<Map<String, CampusRoute>>
connectedProvider               StreamProvider<bool>
sectionByIdProvider             Provider.family<Section?, String>
locationByIdProvider            Provider.family<CampusLocation?, String>
locationsBySectionProvider      Provider.family<AsyncValue<List<CampusLocation>>, String>
locationCountsProvider          Provider<Map<String, int>>
routeForLocationProvider        Provider.family<CampusRoute?, String>
visitsProvider                  StreamProvider<List<Visit>>
authStateProvider               StreamProvider<User?>
isAdminProvider                 Provider<bool>
authRefreshListenableProvider   Provider<Listenable>
```
Visitor session (`features/mode/visitor_session.dart`): `visitorSessionProvider`
(`Notifier<VisitorSession?>` with `name`, `visitId`). Widgets never touch `FirebaseDatabase` directly.

Router:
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
  routes: [GoRoute(path: '/', builder: (_, __) => const ModeSelectScreen()), ...adminRoutes, ...visitorRoutes],
));
```

### 8.4 Seed data (metre offsets from `AppConfig.campusCenter`, via `GeoUtils.offset(center, east, north)`)
Start point for every route: Main Gate at (0, -180).

| Section (iconKey) | Location | Building / Floor / Room | Person | Offset (E, N) | Waypoints after Main Gate |
|---|---|---|---|---|---|
| Lecture Rooms (lecture) | Room A-101 | Academic Block A / Ground / A-101 | | (-60, 40) | (0,-60) Â· (-60,-60) note "Turn left at the fountain" Â· dest |
| Lecture Rooms | Room B-204 | Academic Block B / 2nd / B-204 | | (70, 60) | (0,-60) Â· (70,-60) Â· dest note "Take the main stairs to the 2nd floor" |
| Examination Halls (exam) | Main Examination Hall | Admin Block / Ground / | | (-120, -40) | (0,-60) Â· (-120,-60) Â· dest |
| Examination Halls | Exam Hall 2 | Academic Block C / 1st / C-110 | | (120, 140) | none |
| Teachers' Offices (office) | HoD Computer Science Office | Academic Block B / 1st / B-115 | Head of Department (CS) | (80, 70) | (0,-60) Â· (80,-60) Â· dest note "Office is at the end of the 1st floor corridor" |
| Teachers' Offices | Faculty Office A-112 | Academic Block A / 1st / A-112 | Dr. Ahmed Raza | (-50, 55) | none |
| Labs (lab) | Computer Lab 3 | Academic Block C / Ground / C-003 | | (110, 120) | (0,-60) Â· (110,-60) Â· dest note "Lab entrance is at the back of Block C" |
| Labs | Electronics Lab | Academic Block A / Ground / A-010 | | (-80, 20) | none |

Each location gets one short practical description sentence.

### 8.5 `GeoUtils` (pure Dart + latlong2, static methods)
```
double distanceMeters(LatLng a, LatLng b)
double bearingDegrees(LatLng a, LatLng b)              // 0..360
double turnAngle(double inBearing, double outBearing)  // -180..180, + = right
String compassName(double bearing)                     // "north", "north-east", ...
LatLng offset(LatLng origin, double eastM, double northM)
double polylineLength(List<LatLng> pts)
({double alongMeters, double offsetMeters, int segmentIndex, LatLng snapped}) projectOnPolyline(LatLng p, List<LatLng> pts)
LatLng pointAtDistance(List<LatLng> pts, double meters)
String formatDistance(double m)                        // "85 m", "1.2 km"
String formatEta(double m)                             // "3 min walk", "< 1 min walk"
```

### 8.6 `cloudinaryTransform(url, {w, h})`
Inserts `c_fill,w_$w,h_$h,g_auto,q_auto,f_auto/` after `/upload/`; unchanged if not Cloudinary.
800x450 detail headers, 160x160 thumbnails.

## 9. Design system "Wayfinder"

Campus wayfinding signage: calm neutral surfaces, one strong blue for action and the route line,
amber reserved ONLY for the destination. Sections colour-coded like signboards. Flat cards, 1 px outlines.

### 9.1 Tokens: see `lib/core/design/tokens.dart` (WfColors, WfSpace, WfRadius, WfSize, WfMotion, SectionTint).

### 9.2 Section styles
| iconKey | Label | Icon | bg / fg light | bg / fg dark |
|---|---|---|---|---|
| lecture | Lecture Rooms | `Icons.co_present_rounded` | `#DBEAFE` / `#1D4ED8` | `#1B2E5C` / `#9CC0FF` |
| exam | Examination Halls | `Icons.assignment_rounded` | `#EDE9FE` / `#6D28D9` | `#2E2257` / `#C4B5FD` |
| office | Teachers' Offices | `Icons.badge_rounded` | `#CCFBF1` / `#0F766E` | `#123B38` / `#5EEAD4` |
| lab | Labs | `Icons.science_rounded` | `#FEF3C7` / `#B45309` | `#3D2E10` / `#FCD34D` |
| library | Library | `Icons.local_library_rounded` | `#E0E7FF` / `#4338CA` | `#232A5C` / `#A5B4FC` |
| facility | Facilities | `Icons.storefront_rounded` | `#FFE4E6` / `#BE123C` | `#4A1D2A` / `#FDA4AF` |
| other | Other | `Icons.place_rounded` | `#E2E8F0` / `#334155` | `#253043` / `#CBD5E1` |

Material Rounded icons only. No emoji.

### 9.3 Typography (Inter)
| Slot | Size / line | Weight | Use |
|---|---|---|---|
| headlineSmall | 26/32, ls -0.4 | 700 | Home titles |
| titleLarge | 20/26 | 600 | App bar, detail name |
| titleMedium | 16/22 | 600 | Card/tile titles |
| bodyLarge | 16/24 | 400 | Body |
| bodyMedium | 14/20 | 400 | Secondary (inkMuted) |
| labelLarge | 15/20 | 600 | Buttons |
| labelSmall | 11/14, ls 0.8, UPPERCASE | 700 | SectionBadge |
Numbers use tabular figures. Sentence case everywhere.

### 9.4 Theme rules
ColorScheme from tokens (not fromSeed). Scaffold bg = background. Cards: surface, elevation 0, 1 px outline,
radius lg. AppBar: background colour, no elevation, scrolledUnderElevation 0. FilledButton/OutlinedButton
height 52, radius md. Inputs filled surfaceMuted, radius md, no border until focus (2 px primary), label
always visible. Chips pill. SnackBar floating, radius md, ink bg. BottomSheet top radius xl, drag handle.
`ThemeMode.system`.

### 9.5 Shared widgets (`lib/core/widgets/`)
| Widget | Spec |
|---|---|
| `SectionBadge(section)` | Pill, tint bg, 14 dp icon + UPPERCASE labelSmall in tint fg, height 24 |
| `SectionCard(section, count, {onTap, trailing, dense})` | 44 dp icon tile, name (2 lines), "N locations"; grid or full-width row |
| `LocationTile(location, section, {onTap, trailing, showSection})` | 48 dp thumb or tinted icon, name, placeLine, optional person line, optional badge, min height 72, Hero `loc-img-{id}` |
| `InfoRow(icon, label, value)` | Hidden when value empty |
| `EmptyState(icon, title, message, {actionLabel, onAction})` | 64 dp circle, title, message, optional tonal button |
| `ErrorView(message, onRetry)` | `Icons.cloud_off_rounded`, "Try again" |
| `SkeletonList(count)` / `SkeletonGrid(count)` | Static blocks, 1.2 s opacity pulse, off under reduced motion |
| `ConfirmDialog.show(context, {title, message, confirmLabel, destructive})` | `Future<bool>`, danger colour when destructive |
| `OfflineBanner()` | Watches `connectedProvider`, 36 dp warning strip "Offline. Showing saved data." |
| `CampusMap({center, zoom, children, interactive, onTap, controller})` | FlutterMap + CARTO tiles by brightness + attribution |
| `DestinationPin`, `StartPin`, `UserDot(heading)`, `WaypointMarker(index)` | Map markers |
| `routePolyline(points, {traveled})` | Width 6, primary, white casing; traveled = outline colour |
| `AdminPill()` | Small "ADMIN" pill for admin app bars |

### 9.6 Wording: see `lib/core/config/app_strings.dart` (single source for both modes).

### 9.7 Motion
Everything via `WfMotion.of(context, ...)`. Welcome route-draw intro (first launch only), card press scale
0.98, Hero tile -> details, AnimatedSwitcher on step change, arrival card fade+scale with haptic, offline
banner AnimatedSize. Do NOT animate list entrances, staggered grids, search results, custom page transitions.

### 9.8 Mobile quality rules
SafeArea everywhere; 48 dp touch targets; no overflow at 360 dp and text scale 1.3 (maxLines + ellipsis, Wrap
for chips); forms scroll with keyboard; PopScope "Discard changes?"; builder lists with `ValueKey(id)`;
every async screen has loading/error/empty; every delete via ConfirmDialog; every save shows a SnackBar.

### 9.9 Anti-slop
No gradients, glassmorphism, glows, emoji, mixed icon families, colours outside tokens, marketing heroes,
heavy shadows on list cards, placeholder-only labels, lorem ipsum. Amber only for destination; blue only for
actions and the route.

## 10. Priority
P0 CRUD + browse + search + details + map with route and steps.
P1 simulated walk + arrival + photos + live sync + welcome animation + name step + visitor log.
P2 GPS route recording, stats row, polish.
