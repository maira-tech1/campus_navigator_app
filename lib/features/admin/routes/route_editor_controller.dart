import 'dart:async';

import 'package:campusnav/core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../shared/location_access.dart';

enum RouteEditMode { tap, record }

enum RouteSaveResult { tooFewPoints, saved, queued, failed }

class RouteEditorState {
  const RouteEditorState({
    this.startName = AppStrings.mainGate,
    this.points = const [],
    this.mode = RouteEditMode.tap,
    this.isRecording = false,
    this.permissionError,
    this.saving = false,
    this.loaded = false,
    this.usedGps = false,
    this.dirty = false,
  });

  final String startName;
  final List<Waypoint> points;
  final RouteEditMode mode;
  final bool isRecording;

  /// Only [LocationAccess.denied] or [LocationAccess.deniedForever]; shown as
  /// an inline banner. Service-off is a one-shot SnackBar, not state.
  final LocationAccess? permissionError;
  final bool saving;

  /// True once the saved route (or its absence) has been read.
  final bool loaded;

  /// Any point came from GPS recording.
  final bool usedGps;
  final bool dirty;

  double get lengthMeters =>
      GeoUtils.polylineLength([for (final w in points) w.point]);

  RouteEditorState copyWith({
    String? startName,
    List<Waypoint>? points,
    RouteEditMode? mode,
    bool? isRecording,
    Object? permissionError = _unset,
    bool? saving,
    bool? loaded,
    bool? usedGps,
    bool? dirty,
  }) => RouteEditorState(
    startName: startName ?? this.startName,
    points: points ?? this.points,
    mode: mode ?? this.mode,
    isRecording: isRecording ?? this.isRecording,
    permissionError: identical(permissionError, _unset)
        ? this.permissionError
        : permissionError as LocationAccess?,
    saving: saving ?? this.saving,
    loaded: loaded ?? this.loaded,
    usedGps: usedGps ?? this.usedGps,
    dirty: dirty ?? this.dirty,
  );
}

const _unset = Object();

final routeEditorProvider = NotifierProvider.autoDispose
    .family<RouteEditorController, RouteEditorState, String>(
      RouteEditorController.new,
    );

class RouteEditorController extends Notifier<RouteEditorState> {
  RouteEditorController(this.locationId);
  final String locationId;

  StreamSubscription<Position>? _gps;

  @override
  RouteEditorState build() {
    ref.onDispose(() => _gps?.cancel());

    // Read once: later stream updates must not overwrite the admin's edits.
    final routes = ref.read(routesProvider);
    if (routes.hasValue || routes.hasError) return _fromRoute(routes.value);
    ref.listen(routesProvider, (_, next) {
      if (state.loaded || !(next.hasValue || next.hasError)) return;
      state = _fromRoute(next.value);
    });
    return const RouteEditorState();
  }

  RouteEditorState _fromRoute(Map<String, CampusRoute>? routes) {
    final route = routes?[locationId];
    if (route == null) return const RouteEditorState(loaded: true);
    return RouteEditorState(
      startName: route.startName,
      points: route.waypoints,
      usedGps: route.source == CampusRoute.sourceGps,
      loaded: true,
    );
  }

  void setStartName(String name) {
    if (name == state.startName) return;
    state = state.copyWith(startName: name, dirty: true);
  }

  void addPoint(LatLng p) => state = state.copyWith(
    points: [...state.points, Waypoint.fromLatLng(p)],
    dirty: true,
  );

  void undo() {
    if (state.points.isEmpty) return;
    final points = state.points.sublist(0, state.points.length - 1);
    state = state.copyWith(
      points: points,
      usedGps: points.isEmpty ? false : null,
      dirty: true,
    );
  }

  void clear() {
    _stopGps();
    state = state.copyWith(
      points: const [],
      isRecording: false,
      usedGps: false,
      dirty: true,
    );
  }

  void setNote(int index, String? note) {
    if (index < 0 || index >= state.points.length) return;
    final points = [...state.points];
    points[index] = points[index].copyWith(note: note);
    state = state.copyWith(points: points, dirty: true);
  }

  void removeAt(int index) {
    if (index < 0 || index >= state.points.length) return;
    state = state.copyWith(
      points: [...state.points]..removeAt(index),
      dirty: true,
    );
  }

  /// Record mode needs location access; without it the editor stays in tap
  /// mode. Returns the access result so the screen can react to service-off.
  Future<LocationAccess> setMode(RouteEditMode mode) async {
    if (mode == RouteEditMode.tap) {
      stopRecording();
      state = state.copyWith(mode: RouteEditMode.tap);
      return LocationAccess.granted;
    }
    final access = await _checkAccess();
    if (ref.mounted && access == LocationAccess.granted) {
      state = state.copyWith(mode: RouteEditMode.record);
    }
    return access;
  }

  Future<LocationAccess> startRecording() async {
    if (state.isRecording) return LocationAccess.granted;
    final access = await _checkAccess();
    if (!ref.mounted || access != LocationAccess.granted) return access;
    _stopGps();
    _gps =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 3,
          ),
        ).listen(
          (p) => state = state.copyWith(
            points: [
              ...state.points,
              Waypoint(lat: p.latitude, lng: p.longitude),
            ],
            usedGps: true,
            dirty: true,
          ),
          // Permission revoked or service turned off mid-recording.
          onError: (Object _) => stopRecording(),
        );
    state = state.copyWith(isRecording: true);
    return access;
  }

  void stopRecording() {
    _stopGps();
    if (ref.mounted && state.isRecording) {
      state = state.copyWith(isRecording: false);
    }
  }

  void _stopGps() {
    _gps?.cancel();
    _gps = null;
  }

  Future<LocationAccess> _checkAccess() async {
    final access = await ensureLocationAccess();
    if (!ref.mounted) return access;
    state = switch (access) {
      LocationAccess.granted => state.copyWith(permissionError: null),
      LocationAccess.serviceOff => state.copyWith(mode: RouteEditMode.tap),
      LocationAccess.denied || LocationAccess.deniedForever => state.copyWith(
        mode: RouteEditMode.tap,
        isRecording: false,
        permissionError: access,
      ),
    };
    return access;
  }

  /// Offline writes only complete after reconnect, so they are not awaited
  /// when [online] is false (the result is [RouteSaveResult.queued]).
  Future<RouteSaveResult> save(
    LatLng destination, {
    required bool online,
  }) async {
    if (state.points.length < 2) return RouteSaveResult.tooFewPoints;
    stopRecording();

    final points = [...state.points];
    if (GeoUtils.distanceMeters(points.last.point, destination) > 10) {
      points.add(Waypoint.fromLatLng(destination));
    }
    final name = state.startName.trim();
    final route = CampusRoute(
      locationId: locationId,
      startName: name.isEmpty ? AppStrings.mainGate : name,
      source: state.usedGps ? CampusRoute.sourceGps : CampusRoute.sourceManual,
      waypoints: points,
    );

    state = state.copyWith(saving: true);
    final repo = ref.read(campusRepositoryProvider);
    try {
      if (online) {
        await repo.saveRoute(route);
      } else {
        repo.saveRoute(route).ignore();
      }
    } catch (_) {
      if (ref.mounted) state = state.copyWith(saving: false);
      return RouteSaveResult.failed;
    }
    if (ref.mounted) state = state.copyWith(saving: false, dirty: false);
    return online ? RouteSaveResult.saved : RouteSaveResult.queued;
  }

  /// Same offline rule as [save]. Returns false when the write failed.
  Future<bool> deleteRoute({required bool online}) async {
    stopRecording();
    state = state.copyWith(saving: true);
    final repo = ref.read(campusRepositoryProvider);
    try {
      if (online) {
        await repo.deleteRoute(locationId);
      } else {
        repo.deleteRoute(locationId).ignore();
      }
    } catch (_) {
      if (ref.mounted) state = state.copyWith(saving: false);
      return false;
    }
    if (ref.mounted) state = state.copyWith(saving: false, dirty: false);
    return true;
  }
}
