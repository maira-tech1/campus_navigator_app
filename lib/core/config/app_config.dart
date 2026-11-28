import 'package:latlong2/latlong.dart';

/// App-wide constants shared by Admin and Visitor modes.
abstract final class AppConfig {
  static const campusCenter = LatLng(33.7714, 72.7518); // TODO(team): real campus centre
  static const campusName = 'COMSATS University Islamabad, Wah Campus';
  static const defaultZoom = 17.5, minZoom = 14.0, maxZoom = 19.0;
  static const offCampusMeters = 2000.0;
  static const arrivalMeters = 12.0;
  static const walkingSpeedMps = 1.35;
  static const adminEmail = 'admin@campusnav.app';
  static const cloudinaryCloudName = 'YOUR_CLOUD_NAME';
  static const cloudinaryUploadPreset = 'campusnav_unsigned';
  static const tilesLight =
      'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png';
  static const tilesDark =
      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';
  static const tileSubdomains = ['a', 'b', 'c', 'd'];
  static const defaultStartName = 'Main Gate';
  static const packageId = 'com.example.test_app';
}
