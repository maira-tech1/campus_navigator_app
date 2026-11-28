import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_strings.dart';
import 'app_prefs.dart';

/// Visitor home app bar action: switches to admin mode (contract section 4).
class AdminModeButton extends ConsumerWidget {
  const AdminModeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      icon: const Icon(Icons.admin_panel_settings_rounded),
      tooltip: AppStrings.adminMode,
      onPressed: () {
        AppMode.admin.save(ref.read(sharedPreferencesProvider));
        context.go(AppMode.admin.entryPath);
      },
    );
  }
}
