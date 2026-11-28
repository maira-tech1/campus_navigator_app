import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Outcome of asking for the device position. Admin screens map each
/// case to the UI in the admin prompt (SnackBar / inline banner).
enum LocationAccess { granted, serviceOff, denied, deniedForever }

/// Checks service + permission, requesting permission once. Never throws.
Future<LocationAccess> ensureLocationAccess() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      LocationPermission.denied ||
      LocationPermission.unableToDetermine =>
        LocationAccess.denied,
      _ => LocationAccess.granted,
    };
  } catch (_) {
    return LocationAccess.denied;
  }
}

/// Current position, or null on any failure (timeout 10 s).
Future<LatLng?> currentLatLng() async {
  try {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
    return LatLng(p.latitude, p.longitude);
  } catch (_) {
    return null;
  }
}
