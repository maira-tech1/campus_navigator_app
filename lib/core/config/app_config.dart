import 'package:latlong2/latlong.dart';

/// App-wide constants shared by Admin and Visitor modes.
abstract final class AppConfig {
  // Centre of the OSM campus outline (way 235671345, G.T. Road, Wah Cantt).
  // Campus is ~300 m E-W x ~575 m N-S; seed offsets stay inside it.
  static const campusCenter = LatLng(33.74444, 72.78659);
  /// South end of the main service road (OSM). Same point as the seed's
  /// Main Gate; use it as the default start when a location has no route.
  static const mainGate = LatLng(33.74202, 72.78654);
  static const campusName = 'COMSATS University Islamabad, Wah Campus';
  static const defaultZoom = 17.5, minZoom = 14.0, maxZoom = 19.0;
  static const offCampusMeters = 2000.0;
  static const arrivalMeters = 12.0;
  static const walkingSpeedMps = 1.35;
  static const adminEmail = 'admin@campusnav.app';
  static const cloudinaryCloudName = 'drmq6kiqn';
  static const cloudinaryUploadPreset = 'nav_app';
  static const tilesLight =
      'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png';
  static const tilesDark =
      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';
  static const tileSubdomains = ['a', 'b', 'c', 'd'];
  static const defaultStartName = 'Main Gate';
  static const packageId = 'com.example.test_app';
}
