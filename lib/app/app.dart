import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/router.dart';
import 'package:hidden_places_travel_app/app/theme.dart';
import 'package:hidden_places_travel_app/providers/admin_provider.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';
import 'package:hidden_places_travel_app/providers/places_provider.dart';

/// The running app after Firebase has started.
///
/// It owns the auth provider and the router so both live for the whole
/// session and are disposed together.
class AppRoot extends StatefulWidget {
  /// Creates the provider and router host.
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

/// Creates [AuthProvider] and the router once.
///
/// [initState] runs a single time. Creating the router in [build] would
/// reset navigation on every rebuild.
class _AppRootState extends State<AppRoot> {
  late final AuthProvider _auth;
  late final PlacesProvider _places;
  late final AdminProvider _admin;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _auth = AuthProvider();
    // Places follow auth. The listen stays off until someone is signed in.
    _places = PlacesProvider(auth: _auth);
    // Pending places follow auth too, and only while that person is an admin.
    _admin = AdminProvider(auth: _auth);
    _router = buildAppRouter(_auth);
  }

  @override
  void dispose() {
    // The router, places, and admin listen to auth, so close them first.
    _router.dispose();
    _admin.dispose();
    _places.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // value is used because this state already owns the providers and
    // disposes them.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _auth),
        ChangeNotifierProvider<PlacesProvider>.value(value: _places),
        ChangeNotifierProvider<AdminProvider>.value(value: _admin),
      ],
      child: MaterialApp.router(
        title: AppStrings.appTitle,
        theme: buildAppTheme(),
        routerConfig: _router,
      ),
    );
  }
}
