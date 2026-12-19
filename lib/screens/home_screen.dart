import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/countries.dart';
import 'package:hidden_places_travel_app/app/routes.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';
import 'package:hidden_places_travel_app/providers/places_provider.dart';
import 'package:hidden_places_travel_app/widgets/empty_view.dart';
import 'package:hidden_places_travel_app/widgets/error_view.dart';
import 'package:hidden_places_travel_app/widgets/loading_view.dart';
import 'package:hidden_places_travel_app/widgets/offline_banner.dart';
import 'package:hidden_places_travel_app/widgets/place_card.dart';

/// Approved places, with search, a country filter, and pull-to-refresh.
///
/// The places listen is owned by [PlacesProvider]. It starts after sign-in.
/// This screen only reads that provider and opens other screens.
class HomeScreen extends StatelessWidget {
  /// Creates the home screen.
  const HomeScreen({super.key});

  /// Space under the last card so the add button does not cover it.
  static const EdgeInsets _listPadding = EdgeInsets.fromLTRB(
    AppSpacing.large,
    AppSpacing.medium,
    AppSpacing.large,
    AppSpacing.minTouchTarget * 2,
  );

  @override
  Widget build(BuildContext context) {
    final PlacesProvider places = context.watch<PlacesProvider>();
    final bool isAdmin = context.watch<AuthProvider>().user?.isAdmin ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appTitle),
        automaticallyImplyLeading: false,
        actions: <Widget>[
          IconButton(
            tooltip: AppStrings.profile,
            onPressed: () => context.push(AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
          ),
          if (isAdmin)
            IconButton(
              tooltip: AppStrings.adminPanel,
              onPressed: () => context.push(AppRoutes.admin),
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: AppStrings.addPlace,
        backgroundColor: places.isOffline ? AppColors.border : null,
        foregroundColor: places.isOffline ? AppColors.mutedText : null,
        // Offline adds are refused. A null callback shows the button disabled.
        onPressed: places.isOffline
            ? null
            : () => context.push(AppRoutes.addPlace),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            if (places.isOffline) const OfflineBanner(),
            const _PlaceFilters(),
            if (places.errorMessage != null && places.hasPlaces)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.large,
                  AppSpacing.small,
                  AppSpacing.large,
                  0,
                ),
                child: Text(
                  places.errorMessage!,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.danger),
                ),
              ),
            Expanded(child: _PlaceBody(places: places)),
          ],
        ),
      ),
    );
  }
}

/// Search field and the country dropdown, side by side.
class _PlaceFilters extends StatelessWidget {
  /// Creates the filters.
  const _PlaceFilters();

  @override
  Widget build(BuildContext context) {
    final PlacesProvider places = context.watch<PlacesProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.large,
        AppSpacing.medium,
        AppSpacing.large,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Search takes less of the row. The dropdown needs the rest so
          // "All countries" stays fully visible next to the arrow.
          Expanded(
            flex: 2,
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                labelText: AppStrings.search,
                hintText: AppStrings.searchHint,
              ),
              onChanged: places.setSearch,
            ),
          ),
          const SizedBox(width: AppSpacing.medium),
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<String?>(
              initialValue: places.selectedCountry,
              // The selected label uses the field width and ellipsizes only
              // when a long country name still cannot fit.
              isExpanded: true,
              decoration: const InputDecoration(labelText: AppStrings.country),
              items: <DropdownMenuItem<String?>>[
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    AppStrings.allCountries,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                for (final String name in Countries.all)
                  DropdownMenuItem<String?>(
                    value: name,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: places.setCountry,
            ),
          ),
        ],
      ),
    );
  }
}

/// Spinner, error, empty message, or the place list.
class _PlaceBody extends StatelessWidget {
  /// Creates the list area for [places].
  const _PlaceBody({required this.places});

  /// The provider Home is watching.
  final PlacesProvider places;

  @override
  Widget build(BuildContext context) {
    if (places.isLoading) {
      return const LoadingView();
    }
    if (places.errorMessage != null && !places.hasPlaces && !places.isOffline) {
      return ErrorView(
        message: places.errorMessage!,
        onRetry: () {
          context.read<PlacesProvider>().refresh();
        },
      );
    }
    if (places.places.isEmpty) {
      final String message = places.hasPlaces
          ? AppStrings.noPlacesMatch
          : AppStrings.noPlacesYet;
      // The list must be scrollable or pull-to-refresh cannot start.
      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return RefreshIndicator(
            onRefresh: () => context.read<PlacesProvider>().refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: <Widget>[
                SizedBox(
                  height: constraints.maxHeight,
                  child: EmptyView(
                    icon: Icons.place_outlined,
                    message: message,
                  ),
                ),
              ],
            ),
          );
        },
      );
    }
    return RefreshIndicator(
      onRefresh: () => context.read<PlacesProvider>().refresh(),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: HomeScreen._listPadding,
        itemCount: places.places.length,
        itemBuilder: (BuildContext context, int index) {
          final place = places.places[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.medium),
            child: PlaceCard(
              place: place,
              onTap: () => context.push(AppRoutes.place(place.id)),
            ),
          );
        },
      ),
    );
  }
}
