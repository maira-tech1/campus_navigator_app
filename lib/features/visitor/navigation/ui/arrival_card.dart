import 'package:campusnav/core/core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Replaces the bottom panel on arrival: amber flag, "You have arrived",
/// the place and a Done button. Fades and scales in, with one haptic tap.
class ArrivalCard extends StatefulWidget {
  const ArrivalCard({super.key, required this.location, required this.onDone});

  final CampusLocation location;
  final VoidCallback onDone;

  @override
  State<ArrivalCard> createState() => _ArrivalCardState();
}

class _ArrivalCardState extends State<ArrivalCard> {
  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final loc = widget.location;
    final description = loc.description;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: WfMotion.of(context, WfMotion.enter),
      curve: WfMotion.enterCurve,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
      ),
      child: Material(
        color: scheme.surface,
        elevation: 8,
        shadowColor: scheme.shadow.withValues(alpha: 0.3),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(WfRadius.xl)),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              WfSpace.gutter,
              WfSpace.xl,
              WfSpace.gutter,
              WfSpace.lg,
            ),
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: WfSize.touch,
                        height: WfSize.touch,
                        decoration: const BoxDecoration(
                          color: WfColors.destination,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.flag_rounded, color: WfColors.ink),
                      ),
                      const SizedBox(width: WfSpace.md),
                      Expanded(
                        child: Text(
                          AppStrings.arrived,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: WfSpace.lg),
                  Text(
                    loc.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (loc.placeLine.isNotEmpty)
                    Text(
                      loc.placeLine,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  if (description != null) ...[
                    const SizedBox(height: WfSpace.sm),
                    Text(
                      description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: WfSpace.xl),
                  FilledButton(
                    onPressed: widget.onDone,
                    child: const Text(_done, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _done = 'Done'; // TODO(strings)
