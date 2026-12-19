import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/app/app.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/theme.dart';
import 'package:hidden_places_travel_app/widgets/error_view.dart';
import 'package:hidden_places_travel_app/widgets/loading_view.dart';

/// Starts the app.
///
/// Flutter calls [main] first. [WidgetsFlutterBinding.ensureInitialized] prepares
/// the engine so a plugin can run before the first frame. Firebase is a plugin,
/// so this call has to happen before [Firebase.initializeApp].
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HiddenCornersApp());
}

/// The root of the widget tree.
///
/// It starts Firebase, then shows [AppRoot], which owns the router. Until
/// Firebase is ready this widget shows a spinner or an error on its own.
class HiddenCornersApp extends StatefulWidget {
  /// Creates the root widget.
  const HiddenCornersApp({super.key});

  @override
  State<HiddenCornersApp> createState() => _HiddenCornersAppState();
}

/// Holds the Firebase startup result and rebuilds when it changes.
///
/// A [State] object stays alive while the widget is on screen. [initState]
/// runs once when that object is created, which is the right place to start
/// work that must not run again on every rebuild.
class _HiddenCornersAppState extends State<HiddenCornersApp> {
  /// True after Firebase has started and Firestore persistence is turned off.
  bool _ready = false;

  /// True when startup threw. The screen then shows [ErrorView].
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _startFirebase();
  }

  /// Shows the spinner again, then starts Firebase.
  ///
  /// [setState] is not called from [initState]. The first attempt already
  /// begins with [_ready] and [_failed] false, so only Retry needs this.
  void _retry() {
    setState(() {
      _ready = false;
      _failed = false;
    });
    _startFirebase();
  }

  /// Connects to the Firebase project from `google-services.json`.
  ///
  /// Firestore's own disk cache is turned off so the sqflite database added
  /// later is the only offline copy of places.
  Future<void> _startFirebase() async {
    try {
      // await pauses this function until Firebase has finished starting.
      // The rest of the app keeps running, so the spinner can stay on screen.
      await Firebase.initializeApp();
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );
      // After await, the widget may already have been removed. mounted is
      // false in that case, and setState must not be called.
      if (!mounted) {
        return;
      }
      // setState tells Flutter to call build again with the new values.
      setState(() {
        _ready = true;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // AppRoot brings its own MaterialApp and the router. The startup spinner
    // and the error still need a MaterialApp, because they are shown first.
    if (_ready) {
      return const AppRoot();
    }
    return MaterialApp(
      title: AppStrings.appTitle,
      theme: buildAppTheme(),
      home: _startupHome(),
    );
  }

  /// Spinner or error shown before Firebase has started.
  Widget _startupHome() {
    if (_failed) {
      return Scaffold(
        body: ErrorView(
          message: AppStrings.firebaseStartFailed,
          onRetry: _retry,
        ),
      );
    }
    return const Scaffold(body: LoadingView());
  }
}
