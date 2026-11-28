import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main.dart` with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('override in main'),
);

/// shared_preferences keys (contract section 4 "Modes").
abstract final class PrefKeys {
  static const lastMode = 'last_mode';
  static const visitorName = 'visitor_name';
  static const introSeen = 'intro_seen';
}

enum AppMode {
  visitor('/visitor/welcome'),
  admin('/admin');

  const AppMode(this.entryPath);

  /// Where the app opens when this mode was used last.
  final String entryPath;

  static AppMode? fromPrefs(SharedPreferences prefs) {
    final saved = prefs.getString(PrefKeys.lastMode);
    for (final m in values) {
      if (m.name == saved) return m;
    }
    return null;
  }

  /// Fire-and-forget: remembers this mode for the next launch.
  void save(SharedPreferences prefs) =>
      prefs.setString(PrefKeys.lastMode, name);
}
