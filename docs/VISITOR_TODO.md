# Visitor mode: open items

Visitor mode is complete and reads live data. Admin mode is merged, so most earlier blockers are gone.
What is left is setup on the Firebase console, one seed fix for Member A, and checks with two phones.

## Done (admin merge + visitor clean-up)
- [x] Sample campus: admin "Load sample campus" writes 4 sections, 8 locations and 5 routes on the real
      OSM campus (`seed_data.dart`, `docs/seed/sample_campus.json`).
- [x] Admin routes `/admin/login`, `/admin`, `/admin/visitors` exist. The visitor "Admin mode" button and the
      "I'm an admin" card land on them.
- [x] Route editor, photo upload (Cloudinary) and visitor log screen are built by Member A.
- [x] `AppConfig.campusCenter` and `AppConfig.mainGate` are the real campus points. Visitor fallback start
      (no route) uses `AppConfig.mainGate`. The off-campus check still uses distance from `campusCenter`.
- [x] Old seed issue (Room A-101 note on a right turn) is gone with the new seed.
- [x] Shared strings: every visitor and mode-select string now lives in `AppStrings`. No `TODO(strings)` left.
      Wording is unified where it differed ("The admin deleted it…", "Location permission is off.").
- [x] Admin "Switch to visitor mode" opens `/visitor` with no visitor session. The greeting is hidden and no
      navigation is logged (covered by `test/features/mode/visitor_session_test.dart`).

## For Member A (admin-owned files, not changed by the visitor side)
- [ ] **Seed note on a straight vertex** (`seed_data.dart`, Main Examination Hall): the note
      "Turn left towards the Admin Block" sits on waypoint (-18, -104), where the path goes straight (0°).
      The real left turn (-80°) is one waypoint earlier at (23, -115), so the visitor sees "Turn left" and then
      "Turn left towards the Admin Block" 42 m later. Move the note to (23, -115).
- [ ] *(Minor)* The first leg from Main Gate (-5, -270) to (11, -232) has a bearing of about 23°, so every
      seeded route starts with "Head north-east from Main Gate" even though the road runs almost north.
      Moving the first waypoint about 1 m west (for example (10, -232)) makes it read "Head north".
- [ ] Admin screens still use some inline literals that now exist in `AppStrings`: `'Settings'`
      (location form, map picker, route editor), `'Back'` (login, route editor). Switch them to
      `AppStrings.settings` / `AppStrings.back`. Their location-permission snackbars can reuse
      `AppStrings.locationPermissionOff`.
- [ ] *(Optional)* "Switch to visitor mode" does not save `last_mode`, so the next launch opens admin mode
      again. This may be intended.

## Setup (console)
- [ ] Create the admin user `admin@campusnav.app` in Firebase Auth, or change `AppConfig.adminEmail` and
      `docs/seed/database.rules.json` together to the real email.
- [ ] Deploy the rules (`firebase deploy --only database`, `firebase.json` points at
      `docs/seed/database.rules.json`). Visitors need them to create `/visits`.
- [ ] Walk the seeded Main Gate and routes on site once and adjust pins if a footpath differs from OSM.
- [ ] Windows Developer Mode on (needed for `flutter run` with plugins).

## Verify together (integration, two phones)
- [ ] Admin creates a section, and it appears live on visitor home.
- [ ] Admin adds a location and route. Visitor details shows "Walking route from …" and navigation draws it.
- [ ] Visitor enters a name, and it appears in the admin visitor log. Starting navigation adds the destination.
- [ ] Guest visitor shows as "Guest" in the log.
- [ ] Delete a section or location while the visitor has it open. Visitor shows the "was removed" state
      (details, section list and navigation screen).
- [ ] Admin uploads a photo. Visitor list thumbnail and details header update.
- [ ] Offline: turn on airplane mode on the visitor phone. The offline banner shows and saved data stays browsable.
- [ ] GPS start on campus: deny permission once, then allow. The visitor falls back to Main Gate with a snackbar.
