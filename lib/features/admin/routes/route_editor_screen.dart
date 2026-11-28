import 'package:campusnav/core/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/location_access.dart';
import 'route_editor_controller.dart';
import 'waypoint_sheet.dart';

const _tabular = [FontFeature.tabularFigures()];

class RouteEditorScreen extends ConsumerStatefulWidget {
  const RouteEditorScreen({super.key, required this.locationId});
  final String locationId;

  @override
  ConsumerState<RouteEditorScreen> createState() => _RouteEditorScreenState();
}

class _RouteEditorScreenState extends ConsumerState<RouteEditorScreen> {
  final _map = MapController();
  final _startName = TextEditingController();
  bool _fitted = false;

  /// Set right before our own pop so PopScope does not ask to discard.
  bool _leaving = false;

  NotifierProvider<RouteEditorController, RouteEditorState> get _provider =>
      routeEditorProvider(widget.locationId);
  RouteEditorController get _ctrl => ref.read(_provider.notifier);

  @override
  void initState() {
    super.initState();
    ref.listenManual(_provider, (prev, next) {
      if (next.loaded && !(prev?.loaded ?? false)) {
        _startName.text = next.startName;
      }
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _startName.dispose();
    _map.dispose();
    super.dispose();
  }

  bool get _online => ref.read(connectedProvider).value != false;

  void _leave() {
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/admin');
      }
    });
  }

  void _fitOnce(CampusLocation location, List<Waypoint> points) {
    if (_fitted) return;
    _fitted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        _map.fitCamera(
          CameraFit.coordinates(
            coordinates: [location.point, for (final w in points) w.point],
            padding: const EdgeInsets.all(64),
            maxZoom: AppConfig.defaultZoom,
          ),
        );
      } catch (_) {
        // Map not ready yet: it is already centred on the destination.
      }
    });
  }

  void _showServiceOff() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Turn on location services'),
        action: SnackBarAction(
          label: 'Settings',
          onPressed: () => Geolocator.openLocationSettings().ignore(),
        ),
      ),
    );
  }

  Future<void> _setMode(RouteEditMode mode) async {
    final access = await _ctrl.setMode(mode);
    if (mounted && access == LocationAccess.serviceOff) _showServiceOff();
  }

  Future<void> _toggleRecording(bool recording) async {
    if (recording) {
      _ctrl.stopRecording();
      return;
    }
    final access = await _ctrl.startRecording();
    if (mounted && access == LocationAccess.serviceOff) _showServiceOff();
  }

  Future<void> _editPoint(int index) async {
    final points = ref.read(_provider).points;
    if (index >= points.length) return;
    final result = await showWaypointSheet(
      context,
      index: index,
      note: points[index].note,
    );
    if (!mounted) return;
    switch (result) {
      case WaypointNoteSaved(:final note):
        _ctrl.setNote(index, note);
      case WaypointDeleted():
        _ctrl.removeAt(index);
      case WaypointCancelled():
        break;
    }
  }

  Future<void> _clear() async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Clear all points?',
      message:
          'Every point is removed from the map. '
          'The saved route stays until you save.',
      confirmLabel: 'Clear',
    );
    if (ok && mounted) _ctrl.clear();
  }

  Future<void> _save(CampusLocation location) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await _ctrl.save(location.point, online: _online);
    if (!mounted) return;
    final message = switch (result) {
      RouteSaveResult.tooFewPoints =>
        'Add at least 2 points: the start and the path.',
      RouteSaveResult.saved => 'Route saved',
      RouteSaveResult.queued => AppStrings.savedOffline,
      RouteSaveResult.failed => AppStrings.somethingWentWrong,
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (result == RouteSaveResult.saved || result == RouteSaveResult.queued) {
      HapticFeedback.lightImpact();
      _leave();
    }
  }

  Future<void> _deleteRoute() async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete this route?',
      message: 'Visitors will see the direct path instead.',
      confirmLabel: AppStrings.delete,
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final deleted = await _ctrl.deleteRoute(online: _online);
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          deleted ? 'Route deleted' : AppStrings.somethingWentWrong,
        ),
      ),
    );
    if (deleted) _leave();
  }

  Future<void> _confirmDiscard() async {
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.discardChangesTitle,
      message: 'Your changes to this route will be lost.',
      confirmLabel: AppStrings.discard,
    );
    if (ok && mounted) _leave();
  }

  @override
  Widget build(BuildContext context) {
    final locations = ref.watch(locationsProvider);
    final location = ref.watch(locationByIdProvider(widget.locationId));
    final state = ref.watch(_provider);
    final hasSavedRoute =
        ref.watch(routeForLocationProvider(widget.locationId)) != null;
    // Keeps the connection state live so _online is accurate at save time.
    ref.watch(connectedProvider);

    final Widget body;
    Widget? bottomBar;
    if (location != null && state.loaded) {
      _fitOnce(location, state.points);
      body = _EditorBody(
        location: location,
        state: state,
        mapController: _map,
        startName: _startName,
        onStartNameChanged: _ctrl.setStartName,
        onMapTap: state.mode == RouteEditMode.tap && !state.saving
            ? _ctrl.addPoint
            : null,
        onPointTap: _editPoint,
        onModeChanged: _setMode,
        onToggleRecording: () => _toggleRecording(state.isRecording),
      );
      bottomBar = _BottomBar(
        state: state,
        onUndo: _ctrl.undo,
        onClear: _clear,
        onSave: () => _save(location),
      );
    } else if (locations.hasValue && location == null) {
      body = EmptyState(
        Icons.wrong_location_rounded,
        AppStrings.locationRemoved,
        '',
        actionLabel: 'Back',
        onAction: _leave,
      );
    } else if (locations.hasError && !locations.hasValue) {
      body = ErrorView(
        AppStrings.somethingWentWrong,
        () => ref.invalidate(locationsProvider),
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
    }

    return PopScope(
      canPop: _leaving || !state.dirty || location == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit route'),
          actions: [
            const Center(child: AdminPill()),
            if (hasSavedRoute && location != null)
              PopupMenuButton<void>(
                enabled: !state.saving,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    onTap: _deleteRoute,
                    child: const Text('Delete route'),
                  ),
                ],
              )
            else
              const SizedBox(width: WfSpace.sm),
          ],
        ),
        body: body,
        bottomNavigationBar: bottomBar,
      ),
    );
  }
}

class _EditorBody extends StatelessWidget {
  const _EditorBody({
    required this.location,
    required this.state,
    required this.mapController,
    required this.startName,
    required this.onStartNameChanged,
    required this.onMapTap,
    required this.onPointTap,
    required this.onModeChanged,
    required this.onToggleRecording,
  });

  final CampusLocation location;
  final RouteEditorState state;
  final MapController mapController;
  final TextEditingController startName;
  final ValueChanged<String> onStartNameChanged;
  final void Function(LatLng)? onMapTap;
  final ValueChanged<int> onPointTap;
  final ValueChanged<RouteEditMode> onModeChanged;
  final VoidCallback onToggleRecording;

  @override
  Widget build(BuildContext context) {
    final points = [for (final w in state.points) w.point];
    return LayoutBuilder(
      builder: (context, constraints) {
        final bodyHeight = constraints.maxHeight;
        return Stack(
          children: [
            Positioned.fill(
              child: CampusMap(
                controller: mapController,
                center: location.point,
                onTap: onMapTap,
                children: [
                  PolylineLayer(
                    polylines: [
                      if (points.length >= 2)
                        routePolyline(points, context: context),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: location.point,
                        width: DestinationPin.size,
                        height: DestinationPin.size,
                        alignment: Alignment.topCenter,
                        child: const DestinationPin(),
                      ),
                      for (var i = 0; i < points.length; i++)
                        Marker(
                          key: ValueKey(i),
                          point: points[i],
                          width: WfSize.touch,
                          height: WfSize.touch,
                          child: Semantics(
                            button: true,
                            label: i == 0 ? AppStrings.startPoint : 'Point $i',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onPointTap(i),
                              child: Center(
                                child: i == 0
                                    ? const StartPin()
                                    : WaypointMarker(i),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: ConstrainedBox(
                  // Keeps part of the map visible on short screens; the card
                  // scrolls inside this height.
                  constraints: BoxConstraints(maxHeight: bodyHeight * 0.65),
                  child: _TopCard(
                    location: location,
                    state: state,
                    startName: startName,
                    onStartNameChanged: onStartNameChanged,
                    onModeChanged: onModeChanged,
                    onToggleRecording: onToggleRecording,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TopCard extends StatelessWidget {
  const _TopCard({
    required this.location,
    required this.state,
    required this.startName,
    required this.onStartNameChanged,
    required this.onModeChanged,
    required this.onToggleRecording,
  });

  final CampusLocation location;
  final RouteEditorState state;
  final TextEditingController startName;
  final ValueChanged<String> onStartNameChanged;
  final ValueChanged<RouteEditMode> onModeChanged;
  final VoidCallback onToggleRecording;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final n = state.points.length;
    final error = state.permissionError;

    return Container(
      margin: const EdgeInsets.all(WfSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(WfRadius.lg),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(WfSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              location.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: WfSpace.md),
            TextField(
              controller: startName,
              onChanged: onStartNameChanged,
              enabled: !state.saving,
              maxLength: 40,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Start point name',
                hintText: AppStrings.mainGate,
                counterText: '',
              ),
            ),
            const SizedBox(height: WfSpace.md),
            SegmentedButton<RouteEditMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: RouteEditMode.tap,
                  label: Text(
                    'Tap to add',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment(
                  value: RouteEditMode.record,
                  label: Text(
                    'Record GPS',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              selected: {state.mode},
              onSelectionChanged: state.saving
                  ? null
                  : (selected) => onModeChanged(selected.first),
            ),
            if (error == LocationAccess.denied ||
                error == LocationAccess.deniedForever) ...[
              const SizedBox(height: WfSpace.md),
              _PermissionBanner(forever: error == LocationAccess.deniedForever),
            ],
            if (state.mode == RouteEditMode.record) ...[
              const SizedBox(height: WfSpace.md),
              FilledButton.icon(
                onPressed: state.saving ? null : onToggleRecording,
                icon: Icon(
                  state.isRecording
                      ? Icons.stop_rounded
                      : Icons.fiber_manual_record_rounded,
                ),
                label: Text(
                  state.isRecording ? 'Stop' : 'Start recording',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: WfSpace.sm),
              Text(
                '$n ${n == 1 ? 'point' : 'points'} · '
                '${GeoUtils.formatDistance(state.lengthMeters)}',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontFeatures: _tabular,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({required this.forever});
  final bool forever;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(WfSpace.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(WfRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_disabled_rounded,
                size: WfSize.iconSm + 4,
                color: WfColors.warningOn(context),
              ),
              const SizedBox(width: WfSpace.sm),
              Expanded(
                child: Text(
                  'Location permission is off. You can still tap the map.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          if (forever)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => Geolocator.openAppSettings().ignore(),
                child: const Text('Open settings', maxLines: 1),
              ),
            ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.state,
    required this.onUndo,
    required this.onClear,
    required this.onSave,
  });

  final RouteEditorState state;
  final VoidCallback onUndo;
  final VoidCallback onClear;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final canEdit = state.points.isNotEmpty && !state.saving;

    return Material(
      color: scheme.surface,
      shape: Border(top: BorderSide(color: scheme.outlineVariant)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            WfSpace.gutter,
            WfSpace.sm,
            WfSpace.gutter,
            WfSpace.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total ${GeoUtils.formatDistance(state.lengthMeters)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFeatures: _tabular,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: canEdit ? onUndo : null,
                    icon: const Icon(Icons.undo_rounded),
                    label: const Text('Undo', maxLines: 1),
                  ),
                  TextButton.icon(
                    onPressed: canEdit ? onClear : null,
                    icon: const Icon(Icons.layers_clear_rounded),
                    label: const Text('Clear', maxLines: 1),
                  ),
                ],
              ),
              const SizedBox(height: WfSpace.sm),
              FilledButton.icon(
                onPressed: state.saving ? null : onSave,
                icon: state.saving
                    ? const SizedBox.square(
                        dimension: WfSize.iconSm + 4,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: const Text(
                  'Save route',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
