import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

/// Centred 64 dp icon circle, title, message and optional tonal action.
class EmptyState extends StatelessWidget {
  const EmptyState(
    this.icon,
    this.title,
    this.message, {
    super.key,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? actionIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasAction = actionLabel != null && onAction != null;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(WfSpace.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: WfSpace.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
              if (message.isNotEmpty) ...[
                const SizedBox(height: WfSpace.sm),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (hasAction) ...[
                const SizedBox(height: WfSpace.xl),
                actionIcon == null
                    ? FilledButton.tonal(
                        onPressed: onAction,
                        child: Text(actionLabel!, maxLines: 1, overflow: TextOverflow.ellipsis),
                      )
                    : FilledButton.tonalIcon(
                        onPressed: onAction,
                        icon: Icon(actionIcon),
                        label: Text(actionLabel!, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
