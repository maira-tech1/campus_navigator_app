import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_strings.dart';
import '../../core/data/core_providers.dart';
import '../../core/models/campus_location.dart';
import 'app_prefs.dart';

/// The visitor currently using the app (contract 8.3). `visitId` arrives
/// once the visit record is written; it stays null offline or on failure.
class VisitorSession {
  const VisitorSession({required this.name, this.visitId});

  final String name;
  final String? visitId;

  bool get isGuest => name == AppStrings.guest;

  VisitorSession copyWith({String? name, String? visitId}) => VisitorSession(
        name: name ?? this.name,
        visitId: visitId ?? this.visitId,
      );
}

final visitorSessionProvider =
    NotifierProvider<VisitorSessionNotifier, VisitorSession?>(
        VisitorSessionNotifier.new);

class VisitorSessionNotifier extends Notifier<VisitorSession?> {
  @override
  VisitorSession? build() => null;

  /// Last name entered on this device, '' if none.
  String get savedName =>
      ref.read(sharedPreferencesProvider).getString(PrefKeys.visitorName) ??
      '';

  /// Starts a visit. Never awaits the network: state is set immediately and
  /// `visitId` is filled in when the visit record is written.
  void start(String name) {
    final trimmed = name.trim();
    final resolved = trimmed.isEmpty ? AppStrings.guest : trimmed;
    final session = VisitorSession(name: resolved);
    if (!session.isGuest) {
      ref
          .read(sharedPreferencesProvider)
          .setString(PrefKeys.visitorName, resolved)
          .ignore();
    }
    state = session;
    _logVisit(session);
  }

  Future<void> _logVisit(VisitorSession session) async {
    try {
      final id = await ref.read(campusRepositoryProvider).logVisit(session.name);
      // Only attach the id if this session is still the active one.
      if (ref.mounted && identical(state, session)) {
        state = session.copyWith(visitId: id);
      }
    } catch (_) {
      // Logging is best effort; the visitor flow must never fail on it.
    }
  }

  /// Records a navigation under the current visit. Best effort, never throws.
  void logNavigation(CampusLocation location) {
    final id = state?.visitId;
    if (id == null) return;
    try {
      ref
          .read(campusRepositoryProvider)
          .logNavigation(id, location)
          .catchError((Object _) {});
    } catch (_) {}
  }
}
