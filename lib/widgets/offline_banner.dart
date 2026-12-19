import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';

/// Slim note that home is showing the saved places.
class OfflineBanner extends StatelessWidget {
  /// Creates the banner.
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.large,
        vertical: AppSpacing.small,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Text(
        AppStrings.offlineBanner,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: AppColors.mutedText),
      ),
    );
  }
}
