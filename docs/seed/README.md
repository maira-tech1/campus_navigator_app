# Sample campus data and database rules

Use these files to fill the Firebase Realtime Database (project `nav-app-03`) with the sample
campus without the Admin app, so Visitor mode can be tested right away.

| File | What it is |
|---|---|
| `sample_campus.json` | 5 sections, 10 locations, 6 routes, using real CUI Wah names (see Notes). Same data as `seedSampleCampus()` in `lib/core/data/seed_data.dart`. |
| `database.rules.json` | Realtime Database security rules (contract section 7). |

## Step 1: Import the sample campus

1. Open https://console.firebase.google.com and select project **nav-app-03**.
2. Left menu: **Build > Realtime Database > Data** tab.
   The database URL at the top must be
   `https://nav-app-03-default-rtdb.asia-southeast1.firebasedatabase.app`.
3. Click the **⋮** (three dots) menu at the top right of the data panel > **Import JSON**.
4. Click **Browse**, choose `docs/seed/sample_campus.json` from this repo, then **Import**.
5. You should now see three nodes at the root: `sections`, `locations`, `routes`.

> Importing at the root REPLACES everything in the database (including `visits`).
> Do it only on an empty database or when you want to reset to the sample campus.
> To re-import later without losing visits, select the `sections`, `locations` and `routes`
> nodes one by one and import only that part of the JSON into each node.

## Step 2: Publish the rules

1. Same page, **Rules** tab.
2. Delete everything in the editor and paste the full content of `docs/seed/database.rules.json`.
3. The admin email in the rules is `admin@campusnav.app`. If your admin user in
   **Authentication > Users** has a different email, replace it in BOTH places in the rules
   AND in `lib/core/config/app_config.dart` (`AppConfig.adminEmail`).
4. Click **Publish**.

What the rules allow:
- Everyone can read `sections`, `locations`, `routes` (Visitor mode needs no login).
- Only the admin email can write campus data.
- Visitors can only create visit records; only the admin can read or clear them.

## Step 3: Run Visitor mode

1. Connect an Android phone with USB debugging on (or start an emulator).
2. Windows only: turn on **Developer Mode** (`start ms-settings:developers`), required for plugins.
3. At the repo root: `flutter pub get`, then `flutter run` (or F5 in VS Code and pick the phone).
4. Choose **I'm a visitor**, enter a name, **Continue**.

## Step 4: What to check

- Home shows 5 sections with counts: Lecture Rooms (2), Labs (2), Teachers' Offices (3), Administration (2), Library (1).
- Labs > Electronics Lab: details show "Route ready" with distance and walking time.
- **Start navigation** > Main Gate > Simulate walk ON > Start: the dot walks the blue route,
  steps change, distance and time fall, arrival card at the end. Try 4x / 8x.
- Exam Hall 2 and Faculty Office A-112 have no route: they show the direct-path note.
- Search: "Naeem" (HoD ECE), "Sheraz" (HoD CS), "ORIC", "lab", and "xyz" (no-results message).
- Airplane mode: offline banner appears and the data stays visible.
- After a visit, the Data tab shows a new entry under `visits` with the name and navigations.

## Notes

- Generated from `lib/core/data/seed_data.dart` (same data as **Load sample campus**). Positions
  are traced from OpenStreetMap: Main Gate (`AppConfig.mainGate`) at the south end of the main
  service road, pins on real building footprints, routes along mapped paths.
- Names and people are real, from public CUI Wah sources: blocks (Admin Block, Electrical &
  Computer Engineering Block, Civil Engineering Block, New Faculty Block, Academic Block-I),
  HoDs, the Campus Director and ORIC (Admin Block, Ground floor, Room 18). OSM buildings are
  unnamed, so which footprint is which block is an estimate: fix pins on site in Admin mode.
- Keys are readable (`seed01`, `seed02`, ...). The app does not depend on key format.
