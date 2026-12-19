import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/routes.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';
import 'package:hidden_places_travel_app/providers/places_provider.dart';
import 'package:hidden_places_travel_app/services/place_repository.dart';
import 'package:hidden_places_travel_app/widgets/empty_view.dart';
import 'package:hidden_places_travel_app/widgets/error_view.dart';
import 'package:hidden_places_travel_app/widgets/loading_view.dart';
import 'package:hidden_places_travel_app/widgets/place_status_badge.dart';
import 'package:hidden_places_travel_app/widgets/screen_scaffold.dart';
import 'package:hidden_places_travel_app/widgets/sign_out_button.dart';

/// The signed-in person's places, with edit, delete, and log out.
///
/// The list is owned by [PlacesProvider]. It starts after sign-in and is
/// cleared on sign-out, so this screen only reads it.
class ProfileScreen extends StatelessWidget {
  /// Creates the profile screen.
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final PlacesProvider places = context.watch<PlacesProvider>();
    return ScreenScaffold(
      title: AppStrings.profile,
      scroll: false,
      child: Column(
        children: <Widget>[
          Expanded(child: _ProfileBody(places: places)),
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.large,
              0,
              AppSpacing.large,
              AppSpacing.large,
            ),
            child: SignOutButton(),
          ),
        ],
      ),
    );
  }
}

/// Spinner, error, empty message, or the person's places.
class _ProfileBody extends StatelessWidget {
  /// Creates the list area for [places].
  const _ProfileBody({required this.places});

  /// The provider Profile is watching.
  final PlacesProvider places;

  @override
  Widget build(BuildContext context) {
    if (places.isMyPlacesLoading) {
      return const LoadingView();
    }
    if (places.myPlacesError != null && places.myPlaces.isEmpty) {
      return ErrorView(
        message: places.myPlacesError!,
        onRetry: () {
          context.read<PlacesProvider>().retryMyPlaces();
        },
      );
    }
    if (places.myPlaces.isEmpty) {
      return const EmptyView(
        icon: Icons.place_outlined,
        message: AppStrings.noMyPlaces,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.large,
        AppSpacing.medium,
        AppSpacing.large,
        AppSpacing.medium,
      ),
      itemCount: places.myPlaces.length,
      itemBuilder: (BuildContext context, int index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.medium),
          child: _MyPlaceTile(place: places.myPlaces[index]),
        );
      },
    );
  }
}

/// One of the signed-in person's places.
class _MyPlaceTile extends StatelessWidget {
  /// Creates a row for [place].
  const _MyPlaceTile({required this.place});

  /// The place to show.
  final PlaceModel place;

  @override
  Widget build(BuildContext context) {
    final bool offline = context.watch<PlacesProvider>().isOffline;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: () => context.push(AppRoutes.place(place.id)),
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    '${place.area}, ${place.country}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.mutedText),
                  ),
                  const SizedBox(height: AppSpacing.small),
                  PlaceStatusBadge(status: place.status),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium,
              0,
              AppSpacing.medium,
              AppSpacing.medium,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: ElevatedButton(
                    onPressed: offline
                        ? null
                        : () => context.push(AppRoutes.editPlace(place.id)),
                    child: const Text(AppStrings.editPlace),
                  ),
                ),
                const SizedBox(width: AppSpacing.medium),
                Expanded(
                  child: TextButton.icon(
                    onPressed: offline
                        ? null
                        : () => _confirmDelete(context, place),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text(AppStrings.delete),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks, then deletes [place] and tells the person it is gone.
Future<void> _confirmDelete(BuildContext context, PlaceModel place) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: const Text(AppStrings.deletePlaceTitle),
        content: const Text(AppStrings.deletePlaceMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text(AppStrings.delete),
          ),
        ],
      );
    },
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  final BuildContext screen = context;
  final PlacesProvider places = context.read<PlacesProvider>();
  try {
    await places.deletePlace(place.id);
  } on PlaceFailure catch (error) {
    if (!screen.mounted) {
      return;
    }
    ScaffoldMessenger.of(screen)
        .showSnackBar(SnackBar(content: Text(error.message)));
    return;
  } catch (_) {
    if (!screen.mounted) {
      return;
    }
    ScaffoldMessenger.of(
      screen,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.placeDeleteFailed)));
    return;
  }
  if (!screen.mounted) {
    return;
  }
  ScaffoldMessenger.of(screen)
      .showSnackBar(const SnackBar(content: Text(AppStrings.placeDeleted)));
}
