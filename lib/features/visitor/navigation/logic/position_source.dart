import 'dart:async';

import 'package:campusnav/core/config/app_config.dart';
import 'package:campusnav/core/geo/geo_utils.dart';
import 'package:latlong2/latlong.dart';

/// A stream of user positions (real GPS or a simulated walk).
abstract class PositionSource {
  Stream<LatLng> get stream;
  void dispose();
}

/// Real GPS fixes. The platform stream (Geolocator, high accuracy,
/// 2 m distance filter) is injected by the state layer so this file stays
/// pure Dart and testable.
class GpsPositionSource implements PositionSource {
  GpsPositionSource(Stream<LatLng> fixes) {
    _controller = StreamController<LatLng>(
      onListen: () {
        _sub = fixes.listen(
          _controller.add,
          onError: _controller.addError,
          onDone: _controller.close,
        );
      },
      onCancel: () => _sub?.cancel(),
    );
  }

  late final StreamController<LatLng> _controller;
  StreamSubscription<LatLng>? _sub;

  @override
  Stream<LatLng> get stream => _controller.stream;

  @override
  void dispose() {
    _sub?.cancel();
    _sub = null;
    _controller.close();
  }
}

/// Walks along [path] at walking speed times [speedMultiplier],
/// emitting a point every 200 ms, and stops at the end.
class SimulatedPositionSource implements PositionSource {
  SimulatedPositionSource(
    this.path, {
    double speedMultiplier = 1,
    double startAlong = 0,
    this.tick = const Duration(milliseconds: 200),
  })  : _speed = speedMultiplier,
        _along = startAlong,
        _total = GeoUtils.polylineLength(path) {
    _controller = StreamController<LatLng>(
      onListen: _start,
      onCancel: _stop,
    );
  }

  final List<LatLng> path;
  final Duration tick;
  final double _total;
  late final StreamController<LatLng> _controller;
  Timer? _timer;
  double _speed;
  double _along;

  /// Metres walked so far.
  double get along => _along;

  double get speedMultiplier => _speed;

  /// 1, 4 or 8 in the UI; any positive value works.
  set speedMultiplier(double v) => _speed = v <= 0 ? 1 : v;

  bool get isFinished => _along >= _total;

  @override
  Stream<LatLng> get stream => _controller.stream;

  void _start() {
    _emit();
    if (isFinished) return;
    final seconds = tick.inMicroseconds / Duration.microsecondsPerSecond;
    _timer = Timer.periodic(tick, (_) {
      _along = (_along + AppConfig.walkingSpeedMps * seconds * _speed).clamp(0.0, _total);
      _emit();
      if (isFinished) _stop();
    });
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(GeoUtils.pointAtDistance(path, _along));
    }
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    _controller.close();
  }
}
