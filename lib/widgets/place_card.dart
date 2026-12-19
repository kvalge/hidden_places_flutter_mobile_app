import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';

/// One approved place in the home list.
///
/// The photo keeps a fixed shape so every card lines up. A missing or failed
/// photo shows an icon instead of breaking the card.
class PlaceCard extends StatelessWidget {
  /// Creates a card for [place]. [onTap] opens the detail screen.
  const PlaceCard({required this.place, required this.onTap, super.key});

  /// The place to show.
  final PlaceModel place;

  /// Called when the card is tapped.
  final VoidCallback onTap;

  /// Wide photo shape shared by every card.
  static const double _photoAspectRatio = 16 / 9;

  @override
  Widget build(BuildContext context) {
    final String? imageUrl = place.imageUrls.isEmpty
        ? null
        : place.imageUrls.first;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AspectRatio(
              aspectRatio: _photoAspectRatio,
              child: imageUrl == null
                  ? const _ImageFallback()
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      // loadingBuilder shows a spinner while the bytes arrive.
                      // errorBuilder runs when the address cannot be loaded,
                      // so a bad photo does not throw.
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
                            return const _ImageFallback();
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icon shown when a place has no photo or the photo cannot be loaded.
class _ImageFallback extends StatelessWidget {
  /// Creates the fallback.
  const _ImageFallback();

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
