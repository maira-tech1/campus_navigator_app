import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:campusnav/core/core.dart';

enum _Action { edit, route, delete }

/// Admin list of one section's locations (route /admin/sections/:sid).
class AdminLocationsScreen extends ConsumerWidget {
  const AdminLocationsScreen({super.key, required this.sectionId});

  final String sectionId;

  Future<bool> _confirmDelete(
      BuildContext context, WidgetRef ref, CampusLocation l) async {
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteLocationTitle(l.name),
      message: AppStrings.deleteLocationMessage,
      confirmLabel: AppStrings.delete,
    );
    if (!ok || !context.mounted) return false;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final delete = ref.read(campusRepositoryProvider).deleteLocation(l.id);
      // Offline RTDB writes only complete after reconnect: don't block on them.
      if (ref.read(connectedProvider).value == false) {
        delete.catchError((_) {});
      } else {
        await delete;
      }
      HapticFeedback.lightImpact();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Location deleted')));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text(AppStrings.somethingWentWrong)));
    }
    return true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final section = ref.watch(sectionByIdProvider(sectionId));
    final sectionsLoaded = ref.watch(sectionsProvider).hasValue;

    if (section == null) {
      if (sectionsLoaded) {
        // Section deleted while open (or bad id): leave.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) context.go('/admin');
        });
      }
      return Scaffold(
        appBar: AppBar(),
        body: const SafeArea(child: SkeletonList(6)),
      );
    }

    final locations = ref.watch(locationsBySectionProvider(sectionId));
    final theme = Theme.of(context);
    void add() => context.push('/admin/locations/new?sid=$sectionId');

    return Scaffold(
      appBar: AppBar(
        title: Text(section.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: const [AdminPill(), SizedBox(width: WfSpace.gutter)],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                WfSpace.gutter, 0, WfSpace.gutter, WfSpace.sm),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Flexible(child: SectionBadge(section)),
                  const SizedBox(width: WfSpace.sm),
                  Text(
                    AppStrings.locationsCount(locations.value?.length ?? 0),
                    maxLines: 1,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Add location'),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: locations.when(
                loading: () => const SkeletonList(6),
                error: (_, _) => ErrorView(
                  AppStrings.somethingWentWrong,
                  () => ref.invalidate(locationsProvider),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return EmptyState(
                      SectionStyle.of(section.iconKey).icon,
                      AppStrings.noLocationsIn(section.name),
                      'Add the first location for this section.',
                      actionLabel: 'Add location',
                      onAction: add,
                    );
                  }
                  return ListView.builder(
                    // Clears the extended FAB (56 dp + margins) and the system inset.
                    padding: EdgeInsets.only(
                      bottom: 88 + MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final l = list[i];
                      return Dismissible(
                        key: ValueKey(l.id),
                        direction: DismissDirection.endToStart,
                        // The stream removes the row; never let Dismissible do it.
                        confirmDismiss: (_) async {
                          await _confirmDelete(context, ref, l);
                          return false;
                        },
                        background: Container(
                          color: WfColors.danger,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: WfSpace.xl),
                          child: const Icon(Icons.delete_rounded,
                              color: Colors.white),
                        ),
                        child: LocationTile(
                          l,
                          section,
                          onTap: () =>
                              context.push('/admin/locations/${l.id}/edit'),
                          trailing: _Trailing(
                            hasRoute:
                                ref.watch(routeForLocationProvider(l.id)) != null,
                            onEdit: () =>
                                context.push('/admin/locations/${l.id}/edit'),
                            onRoute: () =>
                                context.push('/admin/locations/${l.id}/route'),
                            onDelete: () => _confirmDelete(context, ref, l),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icon-only route status (28 dp) + 48 dp menu = ~76 dp, so the tile text keeps
/// ~184 dp at 360 dp wide. A text chip (~110 dp) would squeeze names too much.
class _Trailing extends StatelessWidget {
  const _Trailing({
    required this.hasRoute,
    required this.onEdit,
    required this.onRoute,
    required this.onDelete,
  });

  final bool hasRoute;
  final VoidCallback onEdit, onRoute, onDelete;

  @override
  Widget build(BuildContext context) {
    final label = hasRoute ? AppStrings.routeReady : AppStrings.noRoute;
    final color = hasRoute ? WfColors.start : WfColors.warningOn(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: label,
          excludeSemantics: true,
          child: Tooltip(
            message: label,
            triggerMode: TooltipTriggerMode.tap,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: hasRoute ? color.withValues(alpha: 0.14) : null,
                border: hasRoute ? null : Border.all(color: color),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasRoute ? Icons.route_rounded : Icons.alt_route_rounded,
                size: WfSize.iconSm,
                color: color,
              ),
            ),
          ),
        ),
        PopupMenuButton<_Action>(
          tooltip: 'More actions',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (a) => switch (a) {
            _Action.edit => onEdit(),
            _Action.route => onRoute(),
            _Action.delete => onDelete(),
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: _Action.edit, child: Text('Edit')),
            PopupMenuItem(value: _Action.route, child: Text('Edit route')),
            PopupMenuItem(value: _Action.delete, child: Text(AppStrings.delete)),
          ],
        ),
      ],
    );
  }
}
