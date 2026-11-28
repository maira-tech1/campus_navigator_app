import 'dart:async';

import 'package:campusnav/core/core.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/nav_models.dart';
import '../state/navigation_controller.dart';
import 'arrival_card.dart';
import 'nav_bottom_panel.dart';
import 'step_card.dart';

// TODO(strings): move to AppStrings.
const _finding = 'Finding your position…';
const _recenter = 'Recenter';
const _removedTitle = 'This location was removed';
const _removedMessage = 'The campus admin deleted it while you were navigating.';
const _back = 'Back';

/// Route padding when fitting the camera, plus room for the floating overlays.
const double _fitPadding = 64;
const double _stepCardRoom = 112;
const double _panelRoom = 200;

/// Gestures that mean the user is exploring the map, which stops following.
const _userGestures = {
  MapEventSource.dragStart,
  MapEventSource.onDrag,
  MapEventSource.multiFingerGestureStart,
  MapEventSource.onMultiFinger,
  MapEventSource.doubleTap,
  MapEventSource.doubleTapHold,
  MapEventSource.scrollWheel,
};

/// Full-screen map navigation to one location: route line, moving user dot,
/// step card, remaining distance and arrival card.
class NavigationScreen extends ConsumerStatefulWidget {
  const NavigationScreen({
    super.key,
    required this.locationId,
    required this.startMode,
    required this.simulate,
  });

  final String locationId;
  final StartMode startMode;
  final bool simulate;

  @override
  ConsumerState<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends ConsumerState<NavigationScreen> {
  final _map = MapController();
  StreamSubscription<MapEvent>? _mapEvents;
  bool _fitted = false;

  late final NavArgs _args = (
    locationId: widget.locationId,
    startMode: widget.startMode,
    simulate: widget.simulate,
  );

  @override
  void initState() {
    super.initState();
    _mapEvents = _map.mapEventStream.listen(_onMapEvent);
  }

  @override
  void dispose() {
    _mapEvents?.cancel();
    _map.dispose();
    super.dispose();
  }

  NavigationController get _controller => ref.read(navigationControllerProvider(_args).notifier);

  void _onMapEvent(MapEvent e) {
    if ((e is MapEventMoveStart || e is MapEventMove) && _userGestures.contains(e.source)) {
      _controller.setFollowUser(false);
    }
  }

  void _fitRoute({bool stopFollowing = true}) {
    final plan = ref.read(navigationControllerProvider(_args)).plan;
    if (plan == null) return;
    if (stopFollowing) _controller.setFollowUser(false);
    final insets = MediaQuery.paddingOf(context);
    try {
      _map.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(plan.path),
          maxZoom: AppConfig.maxZoom,
          padding: EdgeInsets.fromLTRB(
            _fitPadding,
            _fitPadding + insets.top + _stepCardRoom,
            _fitPadding,
            _fitPadding + insets.bottom + _panelRoom,
          ),
        ),
      );
      _fitted = true;
    } catch (_) {
      // Map not laid out yet; the next frame retries.
    }
  }

  void _scheduleInitialFit() {
    if (_fitted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _fitted) return;
      _fitRoute(stopFollowing: false);
      if (!_fitted) _scheduleInitialFit();
    });
  }

  void _moveTo(LatLng p) {
    try {
      _map.move(p, _map.camera.zoom);
    } catch (_) {
      // Map not ready yet.
    }
  }

  void _recenterOnUser() {
    _controller.setFollowUser(true);
    final user = ref.read(navigationControllerProvider(_args)).user;
    if (user != null) _moveTo(user);
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/visitor/locations/${widget.locationId}');
    }
  }

  void _showMessage(NavMessage msg) {
    final action = msg.action;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg.text),
          action: action == null
              ? null
              : SnackBarAction(
                  label: 'Settings', // TODO(strings)
                  onPressed: () => _controller.openSettings(action),
                ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final provider = navigationControllerProvider(_args);

    ref.listen(provider.select((s) => s.message), (prev, next) {
      if (next != null && next.id != prev?.id) _showMessage(next);
    });
    ref.listen(provider.select((s) => s.plan != null), (_, ready) {
      if (ready) _scheduleInitialFit();
    });
    ref.listen(provider.select((s) => s.user), (_, user) {
      if (user != null && _fitted && ref.read(provider).followUser) _moveTo(user);
    });

    final status = ref.watch(provider.select((s) => s.status));
    final failure = ref.watch(provider.select((s) => s.failure));

    if (status == NavStatus.error) {
      return Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: failure == NavFailure.removed
              ? EmptyState(
                  Icons.location_off_rounded,
                  _removedTitle,
                  _removedMessage,
                  actionLabel: _back,
                  onAction: _leave,
                )
              : ErrorView(AppStrings.somethingWentWrong, () => ref.invalidate(provider)),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CampusMap(
                controller: _map,
                children: [
                  _RouteLayer(args: _args),
                  _PinsLayer(args: _args),
                  _UserLayer(args: _args),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(WfSpace.gutter, WfSpace.sm, WfSpace.gutter, 0),
                child: StepCard(args: _args),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BottomArea(
              args: _args,
              onFitRoute: _fitRoute,
              onRecenter: _recenterOnUser,
              onEnd: _leave,
            ),
          ),
          if (status == NavStatus.locating) const _LocatingOverlay(),
        ],
      ),
    );
  }
}

/// Traveled (outline colour) and remaining (primary) parts of the route.
class _RouteLayer extends ConsumerWidget {
  const _RouteLayer({required this.args});

  final NavArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = navigationControllerProvider(args);
    final path = ref.watch(provider.select((s) => s.plan?.path));
    final split = ref.watch(
      provider.select((s) => (seg: s.progress?.segmentIndex, at: s.progress?.snapped)),
    );
    if (path == null || path.length < 2) return const SizedBox.shrink();

    final seg = split.seg;
    final at = split.at;
    if (seg == null || at == null) {
      return PolylineLayer(polylines: [routePolyline(path, context: context)]);
    }
    final cut = (seg + 1).clamp(1, path.length);
    return PolylineLayer(
      polylines: [
        routePolyline([...path.sublist(0, cut), at], traveled: true, context: context),
        routePolyline([at, ...path.sublist(cut)], context: context),
      ],
    );
  }
}

class _PinsLayer extends ConsumerWidget {
  const _PinsLayer({required this.args});

  final NavArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(navigationControllerProvider(args).select((s) => s.plan));
    if (plan == null) return const SizedBox.shrink();
    return MarkerLayer(
      markers: [
        Marker(
          point: plan.path.first,
          width: StartPin.size,
          height: StartPin.size,
          child: const StartPin(),
        ),
        Marker(
          point: plan.destination,
          width: DestinationPin.size,
          height: DestinationPin.size,
          child: const DestinationPin(),
        ),
      ],
    );
  }
}

class _UserLayer extends ConsumerWidget {
  const _UserLayer({required this.args});

  final NavArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(
      navigationControllerProvider(args).select((s) => (user: s.user, heading: s.progress?.heading)),
    );
    final user = view.user;
    if (user == null) return const SizedBox.shrink();
    return MarkerLayer(
      markers: [
        Marker(
          point: user,
          width: UserDot.size,
          height: UserDot.size,
          child: UserDot(view.heading),
        ),
      ],
    );
  }
}

/// Recenter button above either the bottom panel or the arrival card.
class _BottomArea extends ConsumerWidget {
  const _BottomArea({
    required this.args,
    required this.onFitRoute,
    required this.onRecenter,
    required this.onEnd,
  });

  final NavArgs args;
  final VoidCallback onFitRoute;
  final VoidCallback onRecenter;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = navigationControllerProvider(args);
    final hasPlan = ref.watch(provider.select((s) => s.plan != null));
    if (!hasPlan) return const SizedBox.shrink();
    final arrived = ref.watch(provider.select((s) => s.status == NavStatus.arrived));
    final showRecenter = ref.watch(provider.select((s) => !s.followUser)) && !arrived;

    final Widget panel;
    if (arrived) {
      final location = ref.watch(provider.select((s) => s.location));
      panel = location == null
          ? const SizedBox.shrink()
          : ArrivalCard(location: location, onDone: onEnd);
    } else {
      panel = NavBottomPanel(args: args, onFitRoute: onFitRoute, onEnd: onEnd);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (showRecenter)
          Padding(
            padding: const EdgeInsets.only(right: WfSpace.gutter, bottom: WfSpace.md),
            child: FloatingActionButton.small(
              heroTag: null,
              tooltip: _recenter,
              onPressed: onRecenter,
              child: const Icon(Icons.my_location_rounded),
            ),
          ),
        panel,
      ],
    );
  }
}

class _LocatingOverlay extends StatelessWidget {
  const _LocatingOverlay();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: WfSpace.gutter),
        child: Material(
          color: scheme.surface,
          elevation: 4,
          shadowColor: scheme.shadow.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(WfRadius.lg),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: WfSpace.lg, vertical: WfSpace.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox.square(
                  dimension: WfSize.iconSm + WfSpace.xs,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(width: WfSpace.md),
                Flexible(
                  child: Text(
                    _finding,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
