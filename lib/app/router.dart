import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/routes.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';
import 'package:hidden_places_travel_app/screens/admin_screen.dart';
import 'package:hidden_places_travel_app/screens/home_screen.dart';
import 'package:hidden_places_travel_app/screens/login_screen.dart';
import 'package:hidden_places_travel_app/screens/place_detail_screen.dart';
import 'package:hidden_places_travel_app/screens/place_form_screen.dart';
import 'package:hidden_places_travel_app/screens/profile_screen.dart';
import 'package:hidden_places_travel_app/screens/register_screen.dart';
import 'package:hidden_places_travel_app/screens/splash_screen.dart';
import 'package:hidden_places_travel_app/widgets/screen_scaffold.dart';

/// Builds the router once for the life of [auth].
///
/// [GoRouter] is the app's navigator. [refreshListenable] is the auth
/// provider, which is a [ChangeNotifier]. Every [ChangeNotifier.notifyListeners]
/// makes the router run [redirect] again, so a sign-in or sign-out moves the
/// person without each screen doing it by hand.
GoRouter buildAppRouter(AuthProvider auth) {
  return GoRouter(
    refreshListenable: auth,
    initialLocation: AppRoutes.splash,
    redirect: (BuildContext context, GoRouterState state) {
      return _redirect(auth, state.matchedLocation);
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        builder: (BuildContext context, GoRouterState state) {
          return const SplashScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (BuildContext context, GoRouterState state) {
          return const LoginScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (BuildContext context, GoRouterState state) {
          return const RegisterScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (BuildContext context, GoRouterState state) {
          return const HomeScreen();
        },
      ),
      // Registered before /place/:id so "add" is not read as a place id.
      GoRoute(
        path: AppRoutes.addPlace,
        builder: (BuildContext context, GoRouterState state) {
          return const PlaceFormScreen();
        },
      ),
      GoRoute(
        path: '/place/:id/edit',
        builder: (BuildContext context, GoRouterState state) {
          final String id = state.pathParameters['id'] ?? '';
          return PlaceFormScreen(placeId: id);
        },
      ),
      GoRoute(
        path: '/place/:id',
        builder: (BuildContext context, GoRouterState state) {
          final String id = state.pathParameters['id'] ?? '';
          return PlaceDetailScreen(placeId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (BuildContext context, GoRouterState state) {
          return const ProfileScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (BuildContext context, GoRouterState state) {
          return const AdminScreen();
        },
      ),
    ],
    errorBuilder: (BuildContext context, GoRouterState state) {
      // A signed-in person who opens an address this app does not have
      // lands here. The back arrow on ScreenScaffold returns to home.
      return const ScreenScaffold(
        title: AppStrings.pageNotFound,
        child: Text(AppStrings.pageNotFoundMessage),
      );
    },
  );
}

/// Decides where the person is allowed to be.
///
/// Returns null to stay on [location]. A returned path replaces it.
/// While sign-in state is unknown this only allows the splash route, so the
/// app does not send the person to login or home too early.
String? _redirect(AuthProvider auth, String location) {
  final bool onSplash = location == AppRoutes.splash;
  if (!auth.isAuthKnown) {
    return onSplash ? null : AppRoutes.splash;
  }

  final bool onLogin = location == AppRoutes.login;
  final bool onRegister = location == AppRoutes.register;
  if (!auth.isSignedIn) {
    // Login and register are the only paths a signed-out person may open.
    // Any other path, including one typed as a direct link, comes here.
    if (onLogin || onRegister) {
      return null;
    }
    return AppRoutes.login;
  }

  if (onSplash || onLogin || onRegister) {
    return AppRoutes.home;
  }
  final bool isAdmin = auth.user?.isAdmin ?? false;
  if (location == AppRoutes.admin && !isAdmin) {
    return AppRoutes.home;
  }
  return null;
}
