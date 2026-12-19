import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/widgets/loading_view.dart';

/// Shown while the app does not yet know whether anyone is signed in.
///
/// The router stays here until the auth provider knows whether anyone is signed in.
/// It has no buttons and no back arrow.
class SplashScreen extends StatelessWidget {
  /// Creates the splash screen.
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SafeArea(child: LoadingView()));
  }
}
