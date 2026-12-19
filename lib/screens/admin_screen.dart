import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/routes.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';
import 'package:hidden_places_travel_app/providers/admin_provider.dart';
import 'package:hidden_places_travel_app/providers/places_provider.dart';
import 'package:hidden_places_travel_app/services/place_repository.dart';
import 'package:hidden_places_travel_app/widgets/empty_view.dart';
import 'package:hidden_places_travel_app/widgets/error_view.dart';
import 'package:hidden_places_travel_app/widgets/loading_view.dart';
import 'package:hidden_places_travel_app/widgets/screen_scaffold.dart';

/// Places waiting for review.
///
/// The router sends anyone who is not an admin back to Home. This screen
/// only reads [AdminProvider].
class AdminScreen extends StatelessWidget {
  /// Creates the admin screen.
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AdminProvider admin = context.watch<AdminProvider>();
    final bool offline = context.watch<PlacesProvider>().isOffline;
    return ScreenScaffold(
      title: AppStrings.adminPanel,
      scroll: false,
      child: _AdminBody(admin: admin, offline: offline),
    );
  }
}

/// Spinner, error, empty message, or the pending places.
class _AdminBody extends StatelessWidget {
  /// Creates the list area.
  const _AdminBody({required this.admin, required this.offline});

  /// The provider this screen is watching.
  final AdminProvider admin;

  /// True while the phone has no fresh server snapshot. Actions stay disabled.
  final bool offline;

  @override
  Widget build(BuildContext context) {
    if (admin.isLoading) {
      return const LoadingView();
    }
    if (admin.errorMessage != null && admin.pendingPlaces.isEmpty) {
      return ErrorView(
        message: admin.errorMessage!,
        onRetry: () {
          context.read<AdminProvider>().retry();
        },
      );
    }
    if (admin.pendingPlaces.isEmpty) {
      return const EmptyView(
        icon: Icons.rate_review_outlined,
        message: AppStrings.noPlacesWaiting,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.large,
        AppSpacing.medium,
        AppSpacing.large,
        AppSpacing.large,
      ),
      itemCount: admin.pendingPlaces.length,
      itemBuilder: (BuildContext context, int index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.medium),
          child: _PendingPlaceCard(
            place: admin.pendingPlaces[index],
            offline: offline,
          ),
        );
      },
    );
  }
}

/// One place waiting for review, with approve, reject, and delete.
class _PendingPlaceCard extends StatelessWidget {
  /// Creates a card for [place].
  const _PendingPlaceCard({required this.place, required this.offline});

  /// The pending place.
  final PlaceModel place;

  /// When true, approve, reject, and delete do nothing.
  final bool offline;

  /// Wide photo shape shared by every card.
  static const double _photoAspectRatio = 16 / 9;

  @override
  Widget build(BuildContext context) {
    final String? imageUrl = place.imageUrls.isEmpty
        ? null
        : place.imageUrls.first;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: () => context.push(AppRoutes.place(place.id)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AspectRatio(
                  aspectRatio: _photoAspectRatio,
                  child: imageUrl == null
                      ? const _PhotoFallback()
                      : Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          loadingBuilder:
                              (
                                BuildContext context,
                                Widget child,
                                ImageChunkEvent? progress,
                              ) {
                                if (progress == null) {
                                  return child;
                                }
                                return const Center(
                                  child: SizedBox(
                                    width: AppSpacing.extraLarge,
                                    height: AppSpacing.extraLarge,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                );
                              },
                          errorBuilder:
                              (
                                BuildContext context,
                                Object error,
                                StackTrace? stackTrace,
                              ) {
                                return const _PhotoFallback();
                              },
                        ),
                ),
                Padding(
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
                      Text(
                        AppStrings.addedBy(place.authorName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.mutedText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium,
              0,
              AppSpacing.medium,
              AppSpacing.medium,
            ),
            child: Wrap(
              spacing: AppSpacing.small,
              runSpacing: AppSpacing.small,
              children: <Widget>[
                ElevatedButton(
                  onPressed: offline
                      ? null
                      : () {
                          final AdminProvider admin = context
                              .read<AdminProvider>();
                          _confirmAction(
                            context,
                            title: AppStrings.approvePlaceTitle,
                            message: AppStrings.approvePlaceMessage,
                            confirmLabel: AppStrings.approve,
                            action: () =>
                                admin.setStatus(place.id, PlaceStatus.approved),
                            success: AppStrings.placeApproved,
                            failure: AppStrings.placeSaveFailed,
                          );
                        },
                  child: const Text(AppStrings.approve),
                ),
                TextButton(
                  onPressed: offline
                      ? null
                      : () {
                          final AdminProvider admin = context
                              .read<AdminProvider>();
                          _confirmAction(
                            context,
                            title: AppStrings.rejectPlaceTitle,
                            message: AppStrings.rejectPlaceMessage,
                            confirmLabel: AppStrings.reject,
                            action: () =>
                                admin.setStatus(place.id, PlaceStatus.rejected),
                            success: AppStrings.placeRejected,
                            failure: AppStrings.placeSaveFailed,
                          );
                        },
                  child: const Text(AppStrings.reject),
                ),
                TextButton.icon(
                  onPressed: offline
                      ? null
                      : () {
                          final AdminProvider admin = context
                              .read<AdminProvider>();
                          _confirmAction(
                            context,
                            title: AppStrings.deletePlaceTitle,
                            message: AppStrings.deletePlaceMessage,
                            confirmLabel: AppStrings.delete,
                            danger: true,
                            action: () => admin.deletePlace(place.id),
                            success: AppStrings.placeDeleted,
                            failure: AppStrings.placeDeleteFailed,
                          );
                        },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text(AppStrings.delete),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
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

/// Icon shown when a pending place has no photo or the photo cannot be loaded.
class _PhotoFallback extends StatelessWidget {
  /// Creates the fallback.
  const _PhotoFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: AppColors.mutedText,
          size: AppSpacing.minTouchTarget,
        ),
      ),
    );
  }
}

/// Asks, runs [action], then shows [success] or the error.
///
/// [action] is created before the dialog and does not use [BuildContext].
Future<void> _confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required Future<void> Function() action,
  required String success,
  required String failure,
  bool danger = false,
}) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: danger
                ? TextButton.styleFrom(foregroundColor: AppColors.danger)
                : null,
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  final BuildContext screen = context;
  try {
    await action();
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
    ScaffoldMessenger.of(screen).showSnackBar(SnackBar(content: Text(failure)));
    return;
  }
  if (!screen.mounted) {
    return;
  }
  ScaffoldMessenger.of(screen).showSnackBar(SnackBar(content: Text(success)));
}
