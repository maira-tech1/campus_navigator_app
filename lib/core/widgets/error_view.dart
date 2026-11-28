import 'package:material_ui/material_ui.dart';

import '../config/app_strings.dart';
import 'empty_state.dart';

/// Error state with `Icons.cloud_off_rounded` and a "Try again" button.
class ErrorView extends StatelessWidget {
  const ErrorView(this.message, this.onRetry, {super.key});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      Icons.cloud_off_rounded,
      message,
      '',
      actionLabel: AppStrings.tryAgain,
      actionIcon: Icons.refresh_rounded,
      onAction: onRetry,
    );
  }
}
