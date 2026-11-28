import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:campusnav/core/core.dart';

// TODO(strings): move to AppStrings.
String _photoOf(String name) => 'Photo of $name';
String _mapOf(String name) => 'Map showing $name';
String _openSection(String name) => 'Open section $name';
String _walkingRouteFrom(String start) => 'Walking route from $start';
const _checkingRoute = 'Checking for a walking route';

/// Same rule as the navigation path builder: the destination is appended
/// when the recorded route stops more than this far from it.
const _destinationSnapMeters = 10.0;

/// 16:9 Cloudinary photo, or a 160 dp tinted block with the section icon.
/// Shares `loc-img-{id}` with [LocationTile] for the Hero transition.
class DetailsHeader extends ConsumerWidget {
  const DetailsHeader(this.location, {super.key});

  final CampusLocation location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final iconKey =
        ref.watch(sectionByIdProvider(location.sectionId).select((s) => s?.iconKey)) ?? 'other';
    final style = SectionStyle.of(iconKey);
    final muted = Theme.of(context).colorScheme.surfaceContainerHighest;
    final url = location.imageUrl?.trim() ?? '';

    final iconBlock = Container(
      width: double.infinity,
      height: 160,
      color: style.bg(context),
      alignment: Alignment.center,
      child: Icon(style.icon, size: 64, color: style.fg(context)),
    );

    final Widget content;
    if (url.isEmpty) {
      content = ExcludeSemantics(child: iconBlock);
    } else {
      final cacheWidth =
          (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round();
      content = Semantics(
        image: true,
        label: _photoOf(location.name),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: CachedNetworkImage(
            imageUrl: cloudinaryTransform(url, w: 1600, h: 900),
            fit: BoxFit.cover,
            memCacheWidth: cacheWidth,
            fadeInDuration: WfMotion.of(context, WfMotion.base),
            // The list thumbnail is usually cached already: show it stretched
            // while the full photo loads.
            placeholder: (_, _) => CachedNetworkImage(
              imageUrl: cloudinaryTransform(url, w: 160, h: 160),
              fit: BoxFit.cover,
              fadeInDuration: Duration.zero,
              placeholder: (_, _) => ColoredBox(color: muted),
              errorWidget: (_, _, _) => ColoredBox(color: muted),
            ),
            errorWidget: (_, _, _) => iconBlock,
          ),
        ),
      );
    }

    return Hero(
      tag: 'loc-img-${location.id}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(WfRadius.lg),
        child: content,
      ),
    );
  }
}

/// Tappable [SectionBadge] (48 dp target) that opens the section list.
class DetailsSectionLink extends ConsumerWidget {
  const DetailsSectionLink(this.sectionId, {super.key});

  final String sectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final section = ref.watch(sectionByIdProvider(sectionId));
    if (section == null) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        label: _openSection(section.name),
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(WfRadius.pill),
          onTap: () => context.go('/visitor/sections/${section.id}'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: WfSize.touch),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: SectionBadge(section)),
                const SizedBox(width: WfSpace.xs),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Saved fields; each [InfoRow] hides itself when empty.
class DetailsInfoCard extends StatelessWidget {
  const DetailsInfoCard(this.location, {super.key});

  final CampusLocation location;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: WfSpace.lg, vertical: WfSpace.sm),
        child: Column(
          children: [
            InfoRow(Icons.apartment_rounded, AppStrings.building, location.building),
            InfoRow(Icons.layers_rounded, AppStrings.floor, location.floor),
            InfoRow(Icons.meeting_room_rounded, AppStrings.room, location.room),
            InfoRow(Icons.person_rounded, AppStrings.personInCharge, location.personName),
            InfoRow(Icons.notes_rounded, AppStrings.description, location.description, maxLines: null),
          ],
        ),
      ),
    );
  }
}

/// 180 dp non-interactive map centred on the location with a [DestinationPin].
class DetailsMiniMap extends StatelessWidget {
  const DetailsMiniMap(this.location, {super.key});

  final CampusLocation location;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(WfRadius.lg);
    return Semantics(
      label: _mapOf(location.name),
      child: Container(
        height: 180,
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: CampusMap(
            // Re-centre when the admin moves the location.
            key: ValueKey('${location.lat},${location.lng}'),
            center: location.point,
            interactive: false,
            children: [
              MarkerLayer(
                markers: [
                  Marker(
                    point: location.point,
                    width: DestinationPin.size,
                    height: DestinationPin.size,
                    child: const DestinationPin(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recorded route length + ETA, or the direct-path note.
class DetailsRouteCard extends ConsumerWidget {
  const DetailsRouteCard(this.location, {super.key});

  final CampusLocation location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(routesProvider.select((a) => a.hasValue || a.hasError));
    final route = ref.watch(routeForLocationProvider(location.id));
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    if (!ready) {
      return _StatusCard(
        icon: Icons.route_rounded,
        iconColor: muted,
        title: AppStrings.route,
        subtitle: _checkingRoute,
      );
    }
    if (route == null || route.waypoints.length < 2) {
      return _StatusCard(
        icon: Icons.near_me_rounded,
        iconColor: muted,
        title: AppStrings.noRoute,
        subtitle: AppStrings.directPathNote,
      );
    }
    final points = route.points;
    if (GeoUtils.distanceMeters(points.last, location.point) > _destinationSnapMeters) {
      points.add(location.point);
    }
    final meters = GeoUtils.polylineLength(points);
    return _StatusCard(
      icon: Icons.route_rounded,
      iconColor: WfColors.start,
      title: _walkingRouteFrom(route.startName),
      subtitle: '${GeoUtils.formatDistance(meters)} Â· ${GeoUtils.formatEta(meters)}',
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(WfSpace.lg),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(WfRadius.md),
              ),
              child: Icon(icon, size: 22, color: iconColor),
            ),
            const SizedBox(width: WfSpace.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
