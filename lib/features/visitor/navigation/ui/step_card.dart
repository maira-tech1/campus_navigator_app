import 'package:campusnav/core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/nav_models.dart';
import '../state/navigation_controller.dart';

// TODO(strings): move to AppStrings.
String _inMeters(String d) => 'in $d';
String _forMeters(String d) => 'for $d';

const _tabular = [FontFeature.tabularFigures()];

/// Rounded Material icon for a step (a note on a corner shows its turn).
IconData stepIcon(DirectionStep step) => switch (step.iconKind) {
      StepKind.depart || StepKind.straight => Icons.straight_rounded,
      StepKind.left => Icons.turn_left_rounded,
      StepKind.right => Icons.turn_right_rounded,
      StepKind.uTurn => Icons.u_turn_left_rounded,
      StepKind.note => Icons.info_rounded,
      StepKind.arrive => Icons.flag_rounded,
    };

/// Floating card at the top of the navigation map: the manoeuvre ahead and
/// the distance to it. Rebuilds only when the shown step changes; the
/// distance line rebuilds on its own.
class StepCard extends ConsumerWidget {
  const StepCard({super.key, required this.args});

  final NavArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = navigationControllerProvider(args);
    final plan = ref.watch(provider.select((s) => s.plan));
    final index = ref.watch(provider.select((s) => s.progress?.displayStep ?? 0));
    if (plan == null || plan.steps.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final step = plan.steps[index.clamp(0, plan.steps.length - 1)];

    return Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        color: scheme.surface,
        elevation: 4,
        shadowColor: scheme.shadow.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(WfRadius.lg),
        child: Padding(
          padding: const EdgeInsets.all(WfSpace.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSwitcher(
                duration: WfMotion.of(context, WfMotion.base),
                switchInCurve: WfMotion.enterCurve,
                switchOutCurve: WfMotion.exitCurve,
                transitionBuilder: _fadeSlide,
                layoutBuilder: _topLeftStack,
                child: _StepContent(key: ValueKey(index), step: step),
              ),
              Padding(
                padding: const EdgeInsets.only(left: WfSize.touch + WfSpace.md),
                child: _StepDistance(args: args, isDepart: step.kind == StepKind.depart),
              ),
              if (plan.isDirect) const _DirectNote(),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _fadeSlide(Widget child, Animation<double> animation) => FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, WfSpace.sm * (1 - animation.value)),
            child: child,
          ),
          child: child,
        ),
      );

  static Widget _topLeftStack(Widget? current, List<Widget> previous) => Stack(
        alignment: Alignment.topLeft,
        children: [...previous, ?current],
      );
}

class _StepContent extends StatelessWidget {
  const _StepContent({super.key, required this.step});

  final DirectionStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final detail = step.detail;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: WfSize.touch,
          height: WfSize.touch,
          decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
          child: Icon(stepIcon(step), color: scheme.onPrimaryContainer, size: WfSize.icon),
        ),
        const SizedBox(width: WfSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                step.instruction,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
              if (detail != null)
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "in 40 m" (or "for 60 m" on the depart step). Rebuilds once per metre.
class _StepDistance extends ConsumerWidget {
  const _StepDistance({required this.args, required this.isDepart});

  final NavArgs args;
  final bool isDepart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meters = ref.watch(
      navigationControllerProvider(args).select((s) => s.progress?.toNext.round()),
    );
    if (meters == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final d = GeoUtils.formatDistance(meters.toDouble());
    return Text(
      isDepart ? _forMeters(d) : _inMeters(d),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.primary,
        fontFeatures: _tabular,
      ),
    );
  }
}

class _DirectNote extends StatelessWidget {
  const _DirectNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: WfSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.near_me_rounded, size: WfSize.iconSm, color: muted),
          const SizedBox(width: WfSpace.sm),
          Expanded(
            child: Text(
              AppStrings.directPathNote,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          ),
        ],
      ),
    );
  }
}
