import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';

/// A readable error and a button that tries the request again.
///
/// Screens pass the message they caught. The button calls [onRetry], which
/// is a [VoidCallback]: a function with no arguments and no result.
///
/// The parent must have a height, such as a [Scaffold] body or an [Expanded].
class ErrorView extends StatelessWidget {
  /// Creates an error state for [message]. [onRetry] runs when Retry is tapped.
  const ErrorView({super.key, required this.message, required this.onRetry});

  /// Plain-language explanation of what went wrong.
  final String message;

  /// Called when the user taps Retry.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // The scroll view lets a long message stay readable on a small screen
    // or in landscape, instead of painting a yellow-and-black overflow.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.danger,
              size: AppSpacing.minTouchTarget,
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.large),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}
