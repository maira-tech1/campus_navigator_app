import 'dart:async';

import 'package:campusnav/core/core.dart';
import 'package:campusnav/features/mode/visitor_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../logic/nav_models.dart';
import '../logic/nav_progress.dart';
import '../logic/path_builder.dart';
import '../logic/position_source.dart';

/// Family key: one navigation session per destination, start mode and
/// simulation flag. Records compare by value.
typedef NavArgs = ({String locationId, StartMode startMode, bool simulate});

enum NavStatus { locating, navigating, arrived, error }

/// Why the screen is in [NavStatus.error].
enum NavFailure { removed, loadFailed }

/// What a one-time message's action button opens.
enum NavMessageAction { appSettings, locationSettings }

/// One-time message shown as a SnackBar. [id] makes repeats distinct.
class NavMessage {
  const NavMessage(this.id, this.text, [this.action]);
  final int id;
  final String text;
  final NavMessageAction? action;
}

/// Allowed simulation speeds.
const navSpeeds = [1, 4, 8];

class NavState {
  const NavState({
    this.status = NavStatus.locating,
    this.failure,
    this.location,
    this.plan,
    this.progress,
    this.user,
    this.isSimulated = true,
    this.speed = 1,
    this.followUser = true,
    this.message,
  });

  final NavStatus status;
  final NavFailure? failure;
  final CampusLocation? location;
  final NavPlan? plan;
  final NavProgress? progress;
  final LatLng? user;
  final bool isSimulated;
  final int speed;
  final bool followUser;
  final NavMessage? message;

  NavState copyWith({
    NavStatus? status,
    NavFailure? failure,
    CampusLocation? location,
    NavPlan? plan,
    NavProgress? progress,
    LatLng? user,
    bool? isSimulated,
    int? speed,
    bool? followUser,
    NavMessage? message,
  }) =>
      NavState(
        status: status ?? this.status,
        failure: failure ?? this.failure,
        location: location ?? this.location,
        plan: plan ?? this.plan,
        progress: progress ?? this.progress,
        user: user ?? this.user,
        isSimulated: isSimulated ?? this.isSimulated,
        speed: speed ?? this.speed,
        followUser: followUser ?? this.followUser,
        message: message ?? this.message,
      );
}

final navigationControllerProvider =
    NotifierProvider.autoDispose.family<NavigationController, NavState, NavArgs>(
  NavigationController.new,
);

// TODO(strings): move these to AppStrings.
const _msgOffCampus = 'You seem to be off campus.';
const _msgServiceOff = 'Location is off.';
const _msgDenied = 'Location permission denied.';
const _msgNoFix = 'Could not find your position.';
const _msgSignalLost = 'GPS signal lost.';
const _msgSimulating = 'Simulating the walk.';
String _msgStartingFrom(String name) => 'Starting from $name.';

enum _GpsAccess { ok, serviceOff, denied, deniedForever }

class NavigationController extends Notifier<NavState> {
  NavigationController(this.args);

  final NavArgs args;

  PositionSource? _source;
  StreamSubscription<LatLng>? _sub;
  bool _started = false;
  bool _logged = false;
  int _messageId = 0;

  @override
  NavState build() {
    // build() runs again after ref.invalidate (retry): start from scratch,
    // but never log the same navigation twice.
    _stopSource();
    _started = false;
    ref.onDispose(_stopSource);
    ref.listen(locationsProvider, (_, next) => _onLocations(next));
    Future.microtask(() => _onLocations(ref.read(locationsProvider)));
    return NavState(isSimulated: args.simulate);
  }

  // ---- Public actions -------------------------------------------------------

  void setFollowUser(bool follow) {
    if (state.followUser != follow) state = state.copyWith(followUser: follow);
  }

  void setSpeed(int speed) {
    if (!navSpeeds.contains(speed) || speed == state.speed) return;
    final src = _source;
    if (src is SimulatedPositionSource) src.speedMultiplier = speed.toDouble();
    state = state.copyWith(speed: speed);
  }

  Future<void> openSettings(NavMessageAction action) async {
    try {
      switch (action) {
        case NavMessageAction.appSettings:
          await Geolocator.openAppSettings();
        case NavMessageAction.locationSettings:
          await Geolocator.openLocationSettings();
      }
    } catch (_) {
      // Settings could not be opened; nothing else to do.
    }
  }

  // ---- Location data --------------------------------------------------------

  void _onLocations(AsyncValue<List<CampusLocation>> value) {
    if (!ref.mounted) return;
    final list = value.value;
    if (list == null) {
      if (value.hasError && !_started) {
        state = state.copyWith(status: NavStatus.error, failure: NavFailure.loadFailed);
      }
      return;
    }
    CampusLocation? loc;
    for (final l in list) {
      if (l.id == args.locationId) {
        loc = l;
        break;
      }
    }
    if (loc == null) {
      if (state.status == NavStatus.arrived) return;
      _stopSource();
      state = state.copyWith(status: NavStatus.error, failure: NavFailure.removed);
      return;
    }
    if (_started) {
      // Live edits (name, room, ...) update the panel; the plan stays.
      if (state.status != NavStatus.error) state = state.copyWith(location: loc);
      return;
    }
    _started = true;
    state = state.copyWith(location: loc);
    unawaited(_start(loc));
  }

  // ---- Start-up -------------------------------------------------------------

  Future<void> _start(CampusLocation loc) async {
    try {
      final route = await _loadRoute();
      if (!ref.mounted) return;

      var mode = args.startMode;
      var simulate = args.simulate;
      LatLng? gps;
      final startName = route?.startName ?? AppStrings.mainGate;

      if (mode == StartMode.gps || !simulate) {
        state = state.copyWith(status: NavStatus.locating);
        final access = await _checkAccess();
        if (!ref.mounted) return;
        if (access != _GpsAccess.ok) {
          _post(
            _fallbackText(
              access == _GpsAccess.serviceOff ? _msgServiceOff : _msgDenied,
              startChanged: mode == StartMode.gps,
              simForced: !simulate,
              startName: startName,
            ),
            switch (access) {
              _GpsAccess.serviceOff => NavMessageAction.locationSettings,
              _GpsAccess.deniedForever => NavMessageAction.appSettings,
              _ => null,
            },
          );
          mode = StartMode.route;
          simulate = true;
        } else if (mode == StartMode.gps) {
          gps = await _currentPosition();
          if (!ref.mounted) return;
          if (gps == null) {
            _post(_fallbackText(_msgNoFix, startChanged: true, simForced: false, startName: startName));
            mode = StartMode.route;
          } else if (GeoUtils.distanceMeters(gps, AppConfig.campusCenter) >
              AppConfig.offCampusMeters) {
            // Off campus, real GPS tracking cannot reach the destination.
            _post(_fallbackText(_msgOffCampus,
                startChanged: true, simForced: !simulate, startName: startName));
            mode = StartMode.route;
            gps = null;
            simulate = true;
          }
        }
      }

      _logNavigation(loc);

      final plan = buildPlan(route: route, dest: loc, mode: mode, gps: gps);
      final user = gps ?? plan.path.first;
      final progress = computeProgress(plan, user);
      state = state.copyWith(
        status: progress.arrived ? NavStatus.arrived : NavStatus.navigating,
        plan: plan,
        progress: progress,
        user: user,
        isSimulated: simulate,
      );
      if (!progress.arrived) _listen(simulate ? _simulated(plan, 0) : _gps());
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(status: NavStatus.error, failure: NavFailure.loadFailed);
    }
  }

  /// Routes stream separately from locations; wait briefly for the first value.
  Future<CampusRoute?> _loadRoute() async {
    try {
      final routes = await ref
          .read(routesProvider.future)
          .timeout(const Duration(seconds: 5));
      return routes[args.locationId];
    } catch (_) {
      return ref.read(routeForLocationProvider(args.locationId));
    }
  }

  Future<_GpsAccess> _checkAccess() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return _GpsAccess.serviceOff;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return switch (permission) {
        LocationPermission.always || LocationPermission.whileInUse => _GpsAccess.ok,
        LocationPermission.deniedForever => _GpsAccess.deniedForever,
        _ => _GpsAccess.denied,
      };
    } catch (_) {
      return _GpsAccess.denied;
    }
  }

  Future<LatLng?> _currentPosition() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      ).timeout(const Duration(seconds: 11));
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  void _logNavigation(CampusLocation loc) {
    if (_logged) return;
    _logged = true;
    try {
      ref.read(visitorSessionProvider.notifier).logNavigation(loc);
    } catch (_) {
      // Visit logging is best effort and never blocks navigation.
    }
  }

  // ---- Position stream ------------------------------------------------------

  PositionSource _simulated(NavPlan plan, double startAlong) => SimulatedPositionSource(
        plan.path,
        speedMultiplier: state.speed.toDouble(),
        startAlong: startAlong,
      );

  PositionSource _gps() => GpsPositionSource(
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 2,
          ),
        ).map((p) => LatLng(p.latitude, p.longitude)),
      );

  void _listen(PositionSource source) {
    _stopSource();
    _source = source;
    _sub = source.stream.listen(_onPosition, onError: (_) => _onGpsError());
  }

  void _onPosition(LatLng p) {
    final plan = state.plan;
    if (!ref.mounted || plan == null || state.status != NavStatus.navigating) return;
    final progress = computeProgress(plan, p);
    state = state.copyWith(
      user: p,
      progress: progress,
      status: progress.arrived ? NavStatus.arrived : null,
    );
    if (progress.arrived) _stopSource();
  }

  /// GPS failed mid-walk: continue as a simulated walk from where the user is.
  void _onGpsError() {
    final plan = state.plan;
    if (!ref.mounted || plan == null || state.isSimulated) return;
    _post('$_msgSignalLost $_msgSimulating');
    state = state.copyWith(isSimulated: true);
    _listen(_simulated(plan, state.progress?.along ?? 0));
  }

  void _stopSource() {
    _sub?.cancel();
    _sub = null;
    _source?.dispose();
    _source = null;
  }

  // ---- Messages -------------------------------------------------------------

  void _post(String text, [NavMessageAction? action]) {
    if (!ref.mounted) return;
    state = state.copyWith(message: NavMessage(++_messageId, text, action));
  }

  String _fallbackText(
    String reason, {
    required bool startChanged,
    required bool simForced,
    required String startName,
  }) =>
      [
        reason,
        if (startChanged) _msgStartingFrom(startName),
        if (simForced) _msgSimulating,
      ].join(' ');
}
