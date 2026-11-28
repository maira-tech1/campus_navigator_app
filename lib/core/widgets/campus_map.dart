import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';

/// FlutterMap with CARTO tiles (light/dark by theme) and OSM/CARTO attribution.
///
/// [children] are layered between the tiles and the attribution
/// (polylines, marker layers, ...).
class CampusMap extends StatelessWidget {
  const CampusMap({
    super.key,
    this.center,
    this.zoom,
    this.children = const [],
    this.interactive = true,
    this.onTap,
    this.controller,
  });

  final LatLng? center;
  final double? zoom;
  final List<Widget> children;
  final bool interactive;
  final void Function(LatLng point)? onTap;
  final MapController? controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center ?? AppConfig.campusCenter,
        initialZoom: zoom ?? AppConfig.defaultZoom,
        minZoom: AppConfig.minZoom,
        maxZoom: AppConfig.maxZoom,
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        interactionOptions: interactive
            ? const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              )
            : const InteractionOptions(flags: InteractiveFlag.none),
        onTap: onTap == null ? null : (_, point) => onTap!(point),
      ),
      children: [
        TileLayer(
          urlTemplate: isDark ? AppConfig.tilesDark : AppConfig.tilesLight,
          subdomains: AppConfig.tileSubdomains,
          userAgentPackageName: AppConfig.packageId,
          retinaMode: RetinaMode.isHighDensity(context),
          maxZoom: AppConfig.maxZoom,
        ),
        ...children,
        const RichAttributionWidget(
          showFlutterMapAttribution: false,
          attributions: [
            TextSourceAttribution('OpenStreetMap contributors'),
            TextSourceAttribution('CARTO'),
          ],
        ),
      ],
    );
  }
}
