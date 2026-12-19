import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';

/// An icon and a short message for a list that has nothing to show.
///
/// Each screen chooses its own [icon] and [message], for example a place
/// icon with "No places yet". The muted color shows this is not an error.
///
/// The parent must have a height, such as a [Scaffold] body or an [Expanded].
class EmptyView extends StatelessWidget {
  /// Creates an empty state. [message] is the sentence under [icon].
  const EmptyView({super.key, required this.icon, required this.message});

  /// Symbol that explains the empty state without relying on color alone.
  final IconData icon;

  /// Short, friendly explanation of why the list is empty.
  final String message;

  @override
  Widget build(BuildContext context) {
    // The scroll view keeps the message on screen when the keyboard is open
    // or the phone is rotated.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: AppColors.mutedText,
              size: AppSpacing.minTouchTarget,
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.mutedText),
            ),
          ],
        ),
      ),
    );
  }
}
