import 'package:campusnav/core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/nav_models.dart';

/// Asks where the walk starts and whether to simulate it, then opens the
/// navigation screen for [locationId].
Future<void> showStartPointSheet(BuildContext context, {required String locationId}) async {
  final choice = await showModalBottomSheet<({StartMode mode, bool simulate})>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _StartPointSheet(locationId: locationId),
  );
  if (choice == null || !context.mounted) return;
  final mode = choice.mode;
  final simulate = choice.simulate;
  context.push(
    '/visitor/locations/$locationId/navigate?start=${mode.query}&sim=${simulate ? 1 : 0}',
  );
}

class _StartPointSheet extends ConsumerStatefulWidget {
  const _StartPointSheet({required this.locationId});

  final String locationId;

  @override
  ConsumerState<_StartPointSheet> createState() => _StartPointSheetState();
}

class _StartPointSheetState extends ConsumerState<_StartPointSheet> {
  // Real GPS by default; the controller falls back to the route start and
  // simulation when permission is off or the user is off campus.
  StartMode _mode = StartMode.gps;
  bool _simulate = false;

  @override
  Widget build(BuildContext context) {
    final startName = ref.watch(
          routeForLocationProvider(widget.locationId).select((r) => r?.startName),
        ) ??
        AppStrings.mainGate;
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: WfSpace.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(WfSpace.gutter, 0, WfSpace.gutter, WfSpace.sm),
            child: Text(
              AppStrings.chooseStartPoint,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge,
            ),
          ),
          RadioGroup<StartMode>(
            groupValue: _mode,
            onChanged: (v) {
              if (v != null) setState(() => _mode = v);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile<StartMode>(
                  value: StartMode.route,
                  title: Text(startName, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: const Text(AppStrings.providedStartPoint, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const RadioListTile<StartMode>(
                  value: StartMode.gps,
                  title: Text(AppStrings.myLocation, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(AppStrings.usesGps, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          const Divider(height: WfSpace.lg),
          SwitchListTile(
            value: _simulate,
            onChanged: (v) => setState(() => _simulate = v),
            title: const Text(AppStrings.simulateWalk, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: const Text(AppStrings.simulateWalkHint, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(WfSpace.gutter, WfSpace.lg, WfSpace.gutter, 0),
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).pop((mode: _mode, simulate: _simulate)),
              icon: const Icon(Icons.navigation_rounded),
              label: const Text(AppStrings.start, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ),
    );
  }
}
