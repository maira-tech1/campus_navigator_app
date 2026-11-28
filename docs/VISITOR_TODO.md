# Visitor mode: open items that depend on Admin mode / setup

Visitor mode is built and reads live data, but these items need the admin side (Member A) or console setup.

## Blocked on Admin mode
- [ ] **Sample campus data**: Visitor screens stay empty until the admin taps "Load sample campus"
      (`seedSampleCampus()`, needs admin login because writes are admin-only).
- [ ] **Admin login route** `/admin/login` + dashboard `/admin`: the "Admin mode" button on visitor home
      and the "I'm an admin" card go there; until admin routes exist they show the router error page.
- [ ] **Routes for locations**: "Route ready" on details and the drawn route in navigation need
      routes created in the admin route editor (seed gives 4; others show the direct path fallback).
- [ ] **Photos**: details header and list thumbnails show photos only after the admin uploads them
      (Cloudinary `drmq6kiqn` / preset `nav_app`). Icon fallback is shown until then.
- [ ] **Visitor log screen** `/admin/visitors`: visitor mode already writes visits and navigations;
      the admin screen that lists them is Member A's.

- [ ] **Seed fix (Member A, `seed_data.dart`)**: Room A-101's note "Turn left at the fountain" sits on a
      right turn; the left turn is one waypoint earlier. Move the note to waypoint (-60,-60)'s previous
      vertex or reword it so the step card matches the actual turn.
- [ ] **Shared strings**: visitor screens keep a few private consts marked `// TODO(strings)`;
      move them into `AppStrings` with Member A's agreement.

## Setup (console)
- [ ] `AppConfig.adminEmail` = real admin email; same email in the RTDB rules (contract section 7).
- [ ] Paste RTDB rules from contract section 7 (visitors must be able to create `/visits`).
- [ ] `AppConfig.campusCenter` = real COMSATS Wah campus centre; Main Gate offset (0, -180) checked on site.
- [ ] Windows Developer Mode on (needed for `flutter run` with plugins).

## Verify together (integration, two phones)
- [ ] Admin creates a section -> appears live on visitor home.
- [ ] Admin adds location + route -> visitor details shows "Route ready" and navigation draws it.
- [ ] Visitor enters name -> appears in admin visitor log; starting navigation adds the destination.
- [ ] Delete section/location while visitor has it open -> visitor shows the "was removed" state.
