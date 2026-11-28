import 'package:campusnav/core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/nav_models.dart';
import '../state/navigation_controller.dart';
import 'step_card.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Bottom sheet listing every step of the walk; the active one is highlighted
/// and updates live while the sheet is open.
Future<void> showStepsSheet(BuildContext context, NavArgs args) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
    builder: (_) => _StepsSheet(args: args),
  );
}

class _StepsSheet extends ConsumerWidget {
  const _StepsSheet({required this.args});

  final NavArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = navigationControllerProvider(args);
    final steps = ref.watch(provider.select((s) => s.plan?.steps)) ?? const <DirectionStep>[];
    final active = ref.watch(provider.select((s) => s.progress?.activeStep ?? 0));
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(WfSpace.gutter, 0, WfSpace.gutter, WfSpace.sm),
          child: Text(
            AppStrings.directions,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge,
          ),
        ),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: WfSpace.lg),
            itemCount: steps.length,
            itemBuilder: (context, i) => _StepTile(
              key: ValueKey(i),
              step: steps[i],
              active: i == active,
              done: i < active,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({super.key, required this.step, required this.active, required this.done});

  final DirectionStep step;
  final bool active;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final detail = step.detail;
    final length = step.length > 0 ? GeoUtils.formatDistance(step.length) : null;
    final subtitle = [?detail, ?length].join(AppStrings.separator);

    return ListTile(
      selected: active,
      selectedTileColor: scheme.primaryContainer,
      selectedColor: scheme.onPrimaryContainer,
      contentPadding: const EdgeInsets.symmetric(horizontal: WfSpace.gutter),
      leading: Icon(
        stepIcon(step),
        color: active
            ? scheme.onPrimaryContainer
            : (done ? scheme.outline : scheme.onSurfaceVariant),
      ),
      title: Text(
        step.instruction,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleMedium?.copyWith(
          color: active ? scheme.onPrimaryContainer : (done ? scheme.onSurfaceVariant : null),
        ),
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(fontFeatures: _tabular),
            ),
    );
  }
}
