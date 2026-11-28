import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:campusnav/core/core.dart';

import '../shared/location_access.dart';

/// Full-screen map with a fixed centre pin. Pops the map centre as [LatLng].
class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key, this.initial});

  final LatLng? initial;

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final _controller = MapController();
  late final StreamSubscription<MapEvent> _sub;
  late final ValueNotifier<LatLng> _center =
      ValueNotifier(widget.initial ?? AppConfig.campusCenter);

  @override
  void initState() {
    super.initState();
    _sub = _controller.mapEventStream
        .listen((e) => _center.value = e.camera.center);
  }

  @override
  void dispose() {
    _sub.cancel();
    _center.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _snack(String message, {String? actionLabel, VoidCallback? onAction}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction!),
      ));
  }

  Future<void> _goToMe() async {
    final access = await ensureLocationAccess();
    if (!mounted) return;
    switch (access) {
      case LocationAccess.serviceOff:
        _snack('Turn on location services',
            actionLabel: 'Settings', onAction: Geolocator.openLocationSettings);
      case LocationAccess.denied:
        _snack('Location permission is off. You can still move the map.');
      case LocationAccess.deniedForever:
        _snack('Location permission is off. You can still move the map.',
            actionLabel: 'Open settings', onAction: Geolocator.openAppSettings);
      case LocationAccess.granted:
        final p = await currentLatLng();
        if (!mounted) return;
        if (p == null) {
          _snack('Could not get your location. You can still move the map.');
          return;
        }
        _controller.move(p, _controller.camera.zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Pick location')),
      body: Stack(
        children: [
          CampusMap(
            interactive: true,
            controller: _controller,
            center: widget.initial ?? AppConfig.campusCenter,
          ),
          // Pin tip (circle bottom) sits exactly on the map centre.
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -DestinationPin.size / 2),
                child: const DestinationPin(),
              ),
            ),
          ),
          Positioned(
            top: WfSpace.md,
            left: WfSpace.gutter,
            right: WfSpace.gutter,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: WfSpace.lg, vertical: WfSpace.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(WfRadius.lg),
                boxShadow: [
                  BoxShadow(
                    color: WfColors.ink.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Move the map to place the pin',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  ValueListenableBuilder<LatLng>(
                    valueListenable: _center,
                    builder: (_, c, _) => Text(
                      '${c.latitude.toStringAsFixed(5)}, ${c.longitude.toStringAsFixed(5)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'My location',
        onPressed: _goToMe,
        child: const Icon(Icons.my_location_rounded),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(WfSpace.gutter),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                context.pop(_controller.camera.center);
              },
              child: const Text('Set location here',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ),
      ),
    );
  }
}
