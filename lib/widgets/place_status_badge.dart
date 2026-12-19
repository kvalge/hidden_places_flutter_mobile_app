import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';

/// Small status chip. The word is shown as well as the color.
class PlaceStatusBadge extends StatelessWidget {
  /// Creates a chip for [status].
  const PlaceStatusBadge({required this.status, super.key});

  /// Pending, approved, or rejected.
  final PlaceStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;
    // Each case ends so it does not continue into the next status.
    switch (status) {
      case PlaceStatus.pending:
        color = AppColors.accent;
        label = AppStrings.statusPending;
        break;
      case PlaceStatus.approved:
        color = AppColors.success;
        label = AppStrings.statusApproved;
        break;
      case PlaceStatus.rejected:
        color = AppColors.danger;
        label = AppStrings.statusRejected;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.extraSmall,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: AppSpacing.borderRadius,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: AppColors.onPrimary),
      ),
    );
  }
}
