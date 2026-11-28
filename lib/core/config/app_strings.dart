/// All shared UI wording. Both modes use these, never inline literals.
///
/// Pure Dart (no Flutter imports) so the navigation logic can use it too.
abstract final class AppStrings {
  // App and modes
  static const appName = 'CampusWay';
  static const tagline = 'Find your way around campus';
  static const adminMode = 'Admin mode';
  static const visitorMode = 'Visitor mode';
  static const adminPill = 'ADMIN';

  // Nouns
  static const section = 'Section';
  static const sections = 'Sections';
  static const location = 'Location';
  static const locations = 'Locations';
  static const route = 'Route';
  static const building = 'Building';
  static const floor = 'Floor';
  static const room = 'Room';
  static const personInCharge = 'Person in charge';
  static const description = 'Description';

  // Navigation
  static const startPoint = 'Start point';
  static const mainGate = 'Main Gate';
  static const myLocation = 'My current location';
  static const startNavigation = 'Start navigation';
  static const directions = 'Directions';
  static const routeReady = 'Route ready';
  static const noRoute = 'No route yet';
  static const directPathNote = 'No recorded route. Showing the direct path.';
  static const arrived = 'You have arrived';
  static const offline = 'Offline. Showing saved data.';
  static const checkingRoute = 'Checking for a walking route';
  static String walkingRouteFrom(String start) => 'Walking route from $start';

  // Start point sheet
  static const chooseStartPoint = 'Choose a start point';
  static const providedStartPoint = 'Provided start point';
  static const usesGps = 'Uses GPS';
  static const simulateWalk = 'Simulate walk';
  static const simulateWalkHint = 'Use indoors or when GPS is weak';
  static const start = 'Start';

  // Navigation screen
  static const findingPosition = 'Finding your position…';
  static const recenter = 'Recenter';
  static const steps = 'Steps';
  static const fitRoute = 'Fit route';
  static const end = 'End';
  static const simulatedWalk = 'Simulated walk';
  static String speedMultiplier(int n) => '${n}x';
  static String inDistance(String distance) => 'in $distance';
  static String forDistance(String distance) => 'for $distance';
  static String distanceAndEta(String distance, String eta) =>
      '$distance$separator$eta';
  static const removedWhileNavigating =
      'The admin deleted it while you were navigating.';

  // Turn-by-turn steps
  static String headFrom(String compass, String start) =>
      'Head $compass from $start';
  static const turnLeft = 'Turn left';
  static const turnRight = 'Turn right';
  static const turnAround = 'Turn around';
  static String arriveAt(String name) => 'Arrive at $name';

  // Location (GPS) messages
  static const offCampus = 'You seem to be off campus.';
  static const locationServiceOff = 'Location is off.';
  static const locationPermissionOff = 'Location permission is off.';
  static const noPositionFix = 'Could not find your position.';
  static const gpsSignalLost = 'GPS signal lost.';
  static const simulatingWalk = 'Simulating the walk.';
  static String startingFrom(String name) => 'Starting from $name.';

  // Welcome / mode select
  static const featureSearch = 'Search any place';
  static const featureRoutes = 'Walking routes';
  static const featureOffline = 'Works offline';
  static const welcomeTitle = 'Find any room, office or lab on campus';
  static const modeQuestion = 'How are you using CampusWay today?';
  static const iAmVisitor = "I'm a visitor";
  static const iAmVisitorDesc = 'Browse sections, search and get directions';
  static const iAmAdmin = "I'm an admin";
  static const iAmAdminDesc = 'Manage sections, locations and routes';

  // Visitor name step
  static const askName = "What's your name?";
  static const nameHelper = 'Shown to the campus admin in the visitor log';
  static const continueLabel = 'Continue';
  static const continueAsGuest = 'Continue as guest';
  static const guest = 'Guest';
  static const nameLabel = 'Your name';
  static const nameTooShort = 'Enter at least 2 characters';
  static String greeting(String name) => 'Hi, $name';

  // Visitor home
  static const visitorHomeTitle = 'Where do you need to go?';
  static const browseBySection = 'Browse by section';

  // Location details
  static String photoOf(String name) => 'Photo of $name';
  static String mapOf(String name) => 'Map showing $name';
  static String openSection(String name) => 'Open section $name';

  // Visitor log
  static const visitors = 'Visitors';
  static String visitorsToday(int n) =>
      n == 1 ? '1 visitor today' : '$n visitors today';
  static const noVisitors = 'No visitors yet';

  // Common actions
  static const cancel = 'Cancel';
  static const delete = 'Delete';
  static const save = 'Save';
  static const tryAgain = 'Try again';
  static const back = 'Back';
  static const done = 'Done';
  static const settings = 'Settings';
  static const search = 'Search';
  static const discard = 'Discard';
  static const discardChangesTitle = 'Discard changes?';
  static const savedOffline = 'Saved. Will sync when online.';
  static const locationRemoved = 'This location was removed';
  static const sectionRemoved = 'This section was removed';
  static const removedWhileViewing =
      'The admin deleted it while you were viewing it.';
  static const backToSections = 'Back to sections';

  // Search
  static const searchHint = 'Search rooms, teachers, labs';
  static const searchHelper = 'Search by room, teacher, lab or building';
  static const searchTryLabel = 'Try searching for';
  static const searchSuggestions = ['Lab', 'Exam hall', 'Dr.', 'Block A'];
  static const clearSearch = 'Clear search';
  static const browseSections = 'Browse sections';
  static String resultsCount(int n) => n == 1 ? '1 result' : '$n results';

  // Counts, empty and error states
  static String locationsCount(int n) =>
      n == 1 ? '1 location' : '$n locations';
  static const noSectionsTitle = 'No sections yet';
  static const noSectionsMessage =
      'Campus locations will appear here as soon as the admin adds them.';
  static String noLocationsIn(String section) => 'No locations in $section yet.';
  static const noLocationsMessage = 'Check back later or search all locations.';
  static String noResultsFor(String q) => 'No results for "$q"';
  static const noResultsMessage = 'Check the spelling or browse by section.';
  static const somethingWentWrong =
      'Something went wrong. Check your connection and try again.';

  // Confirmations
  static String deleteSectionTitle(String name) => 'Delete "$name"?';
  static String deleteSectionMessage(int n) => n == 0
      ? 'This section has no locations.'
      : 'This also deletes ${locationsCount(n)} and their routes. This cannot be undone.';
  static String deleteLocationTitle(String name) => 'Delete $name?';
  static const deleteLocationMessage =
      'Its route will also be deleted. This cannot be undone.';

  // Formatting
  /// Joins short facts on one line ("240 m · 3 min walk").
  static const separator = ' · ';

  // Section labels (contract 9.2)
  static String sectionLabel(String iconKey) => switch (iconKey) {
        'lecture' => 'Lecture Rooms',
        'exam' => 'Examination Halls',
        'office' => "Teachers' Offices",
        'lab' => 'Labs',
        'library' => 'Library',
        'facility' => 'Facilities',
        _ => 'Other',
      };
}
