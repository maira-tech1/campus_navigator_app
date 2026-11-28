import 'package:campusnav/core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/navigation_controller.dart';
import 'steps_sheet.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Bottom panel during navigation: remaining distance and ETA, destination,
/// progress bar and actions. Each live part rebuilds on its own.
class NavBottomPanel extends StatelessWidget {
  const NavBottomPanel({
    super.key,
    required this.args,
    required this.onFitRoute,
    required this.onEnd,
  });

  final NavArgs args;
  final VoidCallback onFitRoute;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      elevation: 8,
      shadowColor: scheme.shadow.withValues(alpha: 0.3),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(WfRadius.xl)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(WfSpace.gutter, WfSpace.lg, WfSpace.gutter, WfSpace.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Destination(args: args),
              const SizedBox(height: WfSpace.md),
              Align(alignment: Alignment.centerLeft, child: _Remaining(args: args)),
              const SizedBox(height: WfSpace.lg),
              _Progress(args: args),
              const SizedBox(height: WfSpace.md),
              _SpeedRow(args: args),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => showStepsSheet(context, args),
                      icon: const Icon(Icons.format_list_bulleted_rounded),
                      label: const Text(AppStrings.steps, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  const SizedBox(width: WfSpace.sm),
                  IconButton.outlined(
                    onPressed: onFitRoute,
                    tooltip: AppStrings.fitRoute,
                    constraints: const BoxConstraints.tightFor(width: 52, height: 52),
                    icon: const Icon(Icons.zoom_out_map_rounded),
                  ),
                  const SizedBox(width: WfSpace.sm),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onEnd,
                      child: const Text(AppStrings.end, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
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

/// "240 m · 3 min walk", rebuilt once per metre.
class _Remaining extends ConsumerWidget {
  const _Remaining({required this.args});

  final NavArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meters = ref.watch(
      navigationControllerProvider(args).select((s) => s.progress?.remaining.round() ?? 0),
    ).toDouble();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: WfSpace.md, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(WfRadius.sm),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.directions_walk_rounded, size: WfSize.iconSm, color: scheme.onPrimaryContainer),
        const SizedBox(width: WfSpace.xs),
        Flexible(
          child: Text(
            AppStrings.distanceAndEta(GeoUtils.formatDistance(meters), GeoUtils.formatEta(meters)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: scheme.onPrimaryContainer, fontFeatures: _tabular),
          ),
        ),
      ]),
    );
  }
}

class _Destination extends ConsumerWidget {
  const _Destination({required this.args});

  final NavArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(navigationControllerProvider(args).select((s) => s.location));
    if (loc == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(loc.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        if (loc.placeLine.isNotEmpty)
          Text(loc.placeLine, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
      ],
    );
  }
}

/// Share of the route walked, in 0.5 % steps to avoid needless rebuilds.
class _Progress extends ConsumerWidget {
  const _Progress({required this.args});

  final NavArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permille = ref.watch(
      navigationControllerProvider(args).select((s) => ((s.progress?.fraction ?? 0) * 200).round()),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(WfRadius.pill),
      child: LinearProgressIndicator(value: permille / 200, minHeight: 6),
    );
  }
}

/// 1x / 4x / 8x speed control, only for a simulated walk.
class _SpeedRow extends ConsumerWidget {
  const _SpeedRow({required this.args});

  final NavArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = navigationControllerProvider(args);
    final simulated = ref.watch(provider.select((s) => s.isSimulated));
    if (!simulated) return const SizedBox.shrink();
    final speed = ref.watch(provider.select((s) => s.speed));
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: WfSpace.md),
      child: Row(
        children: [
          Icon(Icons.directions_walk_rounded, size: WfSize.iconSm, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: WfSpace.sm),
          Expanded(
            child: Text(
              AppStrings.simulatedWalk,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: WfSpace.sm),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (final s in navSpeeds)
                ButtonSegment(
                  value: s,
                  label: Text(AppStrings.speedMultiplier(s), style: const TextStyle(fontFeatures: _tabular)),
                ),
            ],
            selected: {speed},
            onSelectionChanged: (v) => ref.read(provider.notifier).setSpeed(v.first),
          ),
        ],
      ),
    );
  }
}
