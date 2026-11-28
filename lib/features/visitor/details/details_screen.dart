import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:campusnav/core/core.dart';
import 'package:campusnav/features/visitor/navigation/ui/start_point_sheet.dart';

import 'details_parts.dart';

// TODO(strings): move to AppStrings.
const _locationRemovedTitle = 'This location was removed';
const _locationRemovedMessage = 'The admin deleted it while you were viewing it.';
const _back = 'Back';

enum _Load { loading, error, ready }

/// `/visitor/locations/:id`: photo, section, info, mini map, route status and
/// the "Start navigation" action. Updates live when the admin edits it.
class DetailsScreen extends ConsumerWidget {
  const DetailsScreen({super.key, required this.locationId});

  final String locationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final load = ref.watch(
      locationsProvider.select(
        (a) => a.hasValue ? _Load.ready : (a.hasError ? _Load.error : _Load.loading),
      ),
    );
    final location = ref.watch(locationByIdProvider(locationId));

    final Widget body;
    if (load == _Load.loading) {
      body = const SkeletonList(4);
    } else if (load == _Load.error) {
      body = ErrorView(AppStrings.somethingWentWrong, () => ref.invalidate(locationsProvider));
    } else if (location == null) {
      body = EmptyState(
        Icons.wrong_location_rounded,
        _locationRemovedTitle,
        _locationRemovedMessage,
        actionLabel: _back,
        actionIcon: Icons.arrow_back_rounded,
        onAction: () => context.canPop() ? context.pop() : context.go('/visitor'),
      );
    } else {
      body = _DetailsContent(location);
    }

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        bottom: location == null,
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(child: body),
          ],
        ),
      ),
      bottomNavigationBar: location == null ? null : _StartBar(locationId),
    );
  }
}

class _DetailsContent extends StatelessWidget {
  const _DetailsContent(this.location);

  final CampusLocation location;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(WfSpace.gutter, 0, WfSpace.gutter, WfSpace.xl),
          sliver: SliverList.list(
            children: [
              DetailsHeader(location),
              const SizedBox(height: WfSpace.lg),
              Semantics(
                header: true,
                child: Text(
                  location.name,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge,
                ),
              ),
              const SizedBox(height: WfSpace.xs),
              DetailsSectionLink(location.sectionId),
              const SizedBox(height: WfSpace.md),
              DetailsInfoCard(location),
              const SizedBox(height: WfSpace.xl),
              Semantics(
                header: true,
                child: Text(AppStrings.location, style: text.titleMedium),
              ),
              const SizedBox(height: WfSpace.sm),
              DetailsMiniMap(location),
              const SizedBox(height: WfSpace.md),
              DetailsRouteCard(location),
            ],
          ),
        ),
      ],
    );
  }
}

/// Sticky bottom action bar.
class _StartBar extends StatelessWidget {
  const _StartBar(this.locationId);

  final String locationId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              WfSpace.gutter, WfSpace.md, WfSpace.gutter, WfSpace.md),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () => showStartPointSheet(context, locationId: locationId),
            icon: const Icon(Icons.navigation_rounded),
            label: const Text(
              AppStrings.startNavigation,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}
