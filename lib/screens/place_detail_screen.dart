import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/routes.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';
import 'package:hidden_places_travel_app/providers/places_provider.dart';
import 'package:hidden_places_travel_app/services/place_repository.dart';
import 'package:hidden_places_travel_app/widgets/error_view.dart';
import 'package:hidden_places_travel_app/widgets/loading_view.dart';
import 'package:hidden_places_travel_app/widgets/place_status_badge.dart';
import 'package:hidden_places_travel_app/widgets/screen_scaffold.dart';

/// One place, opened from Home, and later from Profile or Admin.
///
/// The id comes from the route. An approved place is taken from
/// [PlacesProvider]'s list. Any other id is read with
/// [PlacesProvider.loadPlace], which calls [PlaceRepository.getPlace], so a
/// pending place can still be opened by its author or by an admin.
class PlaceDetailScreen extends StatefulWidget {
  /// Creates the detail screen for [placeId].
  const PlaceDetailScreen({required this.placeId, super.key});

  /// Firestore document id from the path `/place/:id`.
  final String placeId;

  @override
  State<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen> {
  /// True until the place is known, or the read has failed.
  bool _loading = true;

  /// The place to show. Null while loading or after a failed read.
  PlaceModel? _place;

  /// Text for [ErrorView]. Null when there is no error.
  String? _error;

  /// True while Maps is being opened, so the button cannot be tapped twice.
  bool _openingMaps = false;

  @override
  void initState() {
    super.initState();
    // An approved place is already in memory. Show it on the first frame
    // instead of flashing the spinner. A pending place is not in that list.
    final PlaceModel? known = context.read<PlacesProvider>().placeInList(
      widget.placeId,
    );
    if (known != null) {
      _place = known;
      _loading = false;
    } else {
      _load();
    }
  }

  @override
  void didUpdateWidget(PlaceDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placeId != widget.placeId) {
      _load();
    }
  }

  /// Reads the place for the current route id.
  ///
  /// The list is checked again inside [PlacesProvider.loadPlace]. Retry uses
  /// the same path, so a failed read can be tried once more.
  Future<void> _load() async {
    final String id = widget.placeId;
    // The first call happens from initState, before the first frame, and the
    // fields already say "loading". setState is only needed on a later try.
    if (_place != null || _error != null || !_loading) {
      setState(() {
        _loading = true;
        _error = null;
        _place = null;
        _openingMaps = false;
      });
    }
    try {
      final PlaceModel place = await context.read<PlacesProvider>().loadPlace(
        id,
      );
      // The screen may have been closed, or the route id may have changed,
      // while the read was waiting. mounted is false in the first case.
      if (!mounted || widget.placeId != id) {
        return;
      }
      setState(() {
        _place = place;
        _loading = false;
        _error = null;
      });
    } on PlaceFailure catch (error) {
      if (!mounted || widget.placeId != id) {
        return;
      }
      setState(() {
        _place = null;
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted || widget.placeId != id) {
        return;
      }
      setState(() {
        _place = null;
        _loading = false;
        _error = AppStrings.placesLoadFailed;
      });
    }
  }

  /// Opens Google Maps at this place's coordinates.
  ///
  /// [launchUrl] leaves the app. A failure, including a phone with no app
  /// that can open the link, is a snackbar. The place screen stays open.
  Future<void> _openMaps() async {
    final PlaceModel? place = _place;
    if (place == null || _openingMaps) {
      return;
    }
    setState(() => _openingMaps = true);
    // Maps expects the latitude and longitude separated by a comma.
    final Uri url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${place.latitude},${place.longitude}',
    );
    var opened = false;
    try {
      opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!mounted) {
      return;
    }
    setState(() => _openingMaps = false);
    if (!opened) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.mapsOpenFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final PlaceModel? place = _place;
    // The spinner and the error view need a height, so they are not put
    // inside the scroll view. The loaded place scrolls, including in landscape.
    if (_loading || place == null) {
      return ScreenScaffold(
        title: AppStrings.placeDetail,
        scroll: false,
        child: _loading
            ? const LoadingView()
            : ErrorView(
                message: _error ?? AppStrings.placesLoadFailed,
                onRetry: _load,
              ),
      );
    }
    return ScreenScaffold(
      title: place.name,
      child: _PlaceBody(
        place: place,
        openingMaps: _openingMaps,
        onOpenMaps: _openMaps,
      ),
    );
  }
}

/// The loaded place: photos, texts, and the maps button.
class _PlaceBody extends StatelessWidget {
  /// Creates the body for [place].
  const _PlaceBody({
    required this.place,
    required this.openingMaps,
    required this.onOpenMaps,
  });

  /// The place being shown.
  final PlaceModel place;

  /// True while the maps link is opening.
  final bool openingMaps;

  /// Opens the maps link.
  final VoidCallback onOpenMaps;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _PlacePhotos(imageUrls: place.imageUrls),
        const SizedBox(height: AppSpacing.medium),
        Text(place.name, style: text.headlineMedium),
        const SizedBox(height: AppSpacing.small),
        Text(
          '${place.area}, ${place.country}',
          style: text.bodyLarge?.copyWith(color: AppColors.mutedText),
        ),
        const SizedBox(height: AppSpacing.medium),
        Align(
          alignment: Alignment.centerLeft,
          child: PlaceStatusBadge(status: place.status),
        ),
        _Section(title: AppStrings.description, text: place.description),
        _Section(title: AppStrings.howToGetThere, text: place.howToGetThere),
        if (place.extraInfo.trim().isNotEmpty)
          _Section(title: AppStrings.extraInfo, text: place.extraInfo),
        const SizedBox(height: AppSpacing.large),
        Text(AppStrings.addedBy(place.authorName), style: text.bodyLarge),
        if (context.watch<AuthProvider>().user?.uid == place.authorId)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.medium),
            child: ElevatedButton(
              onPressed: () => context.push(AppRoutes.editPlace(place.id)),
              child: const Text(AppStrings.editPlace),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.medium),
          child: ElevatedButton(
            onPressed: openingMaps ? null : onOpenMaps,
            child: openingMaps
                ? const SizedBox(
                    width: AppSpacing.medium,
                    height: AppSpacing.medium,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(AppStrings.openInMaps),
          ),
        ),
      ],
    );
  }
}

/// A heading and the full text under it.
///
/// Cards shorten long text. This screen shows every word, and the page
/// scrolls when that is taller than the screen, including in landscape.
class _Section extends StatelessWidget {
  /// Creates a section titled [title].
  const _Section({required this.title, required this.text});

  /// Short label, such as "Description".
  final String title;

  /// The full place text. It is not limited to one line.
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.large),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.small),
          Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// Swipeable photos, or a placeholder when the place has none.
class _PlacePhotos extends StatefulWidget {
  /// Creates the photo area for [imageUrls].
  const _PlacePhotos({required this.imageUrls});

  /// Cloudinary addresses. Empty means there is nothing to swipe.
  final List<String> imageUrls;

  @override
  State<_PlacePhotos> createState() => _PlacePhotosState();
}

class _PlacePhotosState extends State<_PlacePhotos> {
  /// Wide photo shape, the same ratio as a place card.
  static const double _aspectRatio = 16 / 9;

  /// Index of the photo currently on screen. The dots follow this.
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrls.isEmpty) {
      return const AspectRatio(
        aspectRatio: _aspectRatio,
        child: _PhotoPlaceholder(),
      );
    }
    return Column(
      children: <Widget>[
        ClipRRect(
          borderRadius: AppSpacing.borderRadius,
          child: AspectRatio(
            aspectRatio: _aspectRatio,
            child: PageView.builder(
              itemCount: widget.imageUrls.length,
              // PageView is the carousel. A sideways drag shows the next photo.
              onPageChanged: (int page) {
                setState(() => _page = page);
              },
              itemBuilder: (BuildContext context, int index) {
                return Image.network(
                  widget.imageUrls[index],
                  fit: BoxFit.cover,
                  // loadingBuilder shows a spinner while the bytes arrive.
                  // errorBuilder runs when the address cannot be loaded,
                  // so a bad photo does not throw or break the page.
                  loadingBuilder:
                      (
                        BuildContext context,
                        Widget child,
                        ImageChunkEvent? progress,
                      ) {
                        if (progress == null) {
                          return child;
                        }
                        return const ColoredBox(
                          color: AppColors.background,
                          child: Center(
                            child: SizedBox(
                              width: AppSpacing.extraLarge,
                              height: AppSpacing.extraLarge,
                              child: CircularProgressIndicator(strokeWidth: 2),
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
                        return const _PhotoPlaceholder();
                      },
                );
              },
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        _PageDots(count: widget.imageUrls.length, index: _page),
      ],
    );
  }
}

/// Dots under the carousel. The filled dot is the current photo.
class _PageDots extends StatelessWidget {
  /// Creates [count] dots, with [index] filled.
  const _PageDots({required this.count, required this.index});

  /// How many photos there are.
  final int count;

  /// The photo currently on screen.
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.extraSmall,
            ),
            child: Icon(
              i == index ? Icons.circle : Icons.circle_outlined,
              size: AppSpacing.medium,
              color: i == index ? AppColors.primary : AppColors.mutedText,
            ),
          ),
      ],
    );
  }
}

/// Icon shown when a place has no photo or a photo cannot be loaded.
class _PhotoPlaceholder extends StatelessWidget {
  /// Creates the placeholder.
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.card,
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
