import 'package:material_ui/material_ui.dart';

import '../config/app_strings.dart';
import '../design/tokens.dart';

/// Small "ADMIN" pill for admin app bars (the only visual mode difference).
class AdminPill extends StatelessWidget {
  const AdminPill({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: WfSpace.sm, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(WfRadius.pill),
      ),
      child: Text(
        AppStrings.adminPill.toUpperCase(),
        maxLines: 1,
        style: theme.textTheme.labelSmall?.copyWith(color: scheme.onPrimaryContainer),
      ),
    );
  }
}
