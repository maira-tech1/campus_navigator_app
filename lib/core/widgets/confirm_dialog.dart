import 'package:material_ui/material_ui.dart';

import '../config/app_strings.dart';
import '../design/tokens.dart';

/// Confirmation dialog used before every delete.
abstract final class ConfirmDialog {
  /// Resolves to `true` only when the confirm button is pressed;
  /// `false` on cancel, back or barrier dismiss.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = true,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(child: Text(message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(AppStrings.cancel),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: WfColors.danger,
                      foregroundColor: scheme.onError,
                    )
                  : null,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }
}
