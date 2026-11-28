/// All shared UI wording. Both modes use these, never inline literals.
abstract final class AppStrings {
  // App and modes
  static const appName = 'Campus Navigator';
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

  // Welcome / mode select
  static const welcomeTitle = 'Find any room, office or lab on campus';
  static const modeQuestion = 'How are you using Campus Navigator today?';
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
  static String greeting(String name) => 'Hi, $name';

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
  static const discard = 'Discard';
  static const discardChangesTitle = 'Discard changes?';
  static const savedOffline = 'Saved. Will sync when online.';
  static const locationRemoved = 'This location was removed';

  // Search
  static const searchHint = 'Search rooms, teachers, labs';

  // Counts, empty and error states
  static String locationsCount(int n) =>
      n == 1 ? '1 location' : '$n locations';
  static const noSectionsTitle = 'No sections yet';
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
