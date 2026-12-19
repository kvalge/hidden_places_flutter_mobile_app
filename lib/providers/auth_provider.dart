import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/models/user_model.dart';
import 'package:hidden_places_travel_app/services/auth_service.dart';

/// Holds the signed-in person and the sign-in actions for the screens.
///
/// A [ChangeNotifier] is a class the screens can listen to. [notifyListeners]
/// tells those screens to build again. Screens call this provider. This
/// provider calls [AuthService]. Screens do not call Firebase.
class AuthProvider extends ChangeNotifier {
  /// Starts listening to sign-in changes as soon as the provider is created.
  AuthProvider({AuthService? authService})
    : _auth = authService ?? AuthService() {
    // A Timer runs once after the delay. The splash uses isAuthKnown. If
    // Firebase never answers, this stops the splash from staying up forever.
    _authCheckTimer = Timer(authCheckTimeout, _onAuthCheckTimeout);
    // listen keeps running. The subscription is how we stop it in dispose.
    _subscription = _auth.watchUserId().listen(
      (String? uid) {
        // The callback cannot be awaited by the stream. unawaited marks that
        // on purpose. Errors are handled inside _onUserId.
        unawaited(_onUserId(uid));
      },
      onError: (Object _) {
        _onListenError();
      },
    );
  }

  final AuthService _auth;
  late final StreamSubscription<String?> _subscription;

  /// How long the first sign-in check may take before the splash gives up.
  static const Duration authCheckTimeout = Duration(seconds: 10);

  /// Cancelled when the first check finishes, including the timeout itself.
  Timer? _authCheckTimer;

  /// Raised so a profile read that is already waiting cannot finish later
  /// and overwrite the result of register or sign-in.
  int _profileLoad = 0;

  bool _isAuthKnown = false;
  bool _isBusy = false;
  bool _isRegistering = false;
  UserModel? _user;
  String? _errorMessage;

  /// False until the first sign-in check has finished, or [authCheckTimeout]
  /// has passed.
  ///
  /// The router uses this to keep the splash on screen. It is not the same
  /// as [isBusy], which is only for a button the person tapped. After the
  /// timeout the person is treated as signed out so the splash cannot stay up.
  bool get isAuthKnown => _isAuthKnown;

  /// True while sign-in, registration, or sign-out is waiting on Firebase.
  bool get isBusy => _isBusy;

  /// True from the start of [register] until the profile has been stored.
  ///
  /// Creating the account signs the person in at once. The profile document
  /// is written a moment later. Auth changes are ignored for this whole time.
  bool get isRegistering => _isRegistering;

  /// The signed-in profile, or null when nobody is signed in.
  UserModel? get user => _user;

  /// True when [user] is loaded.
  bool get isSignedIn => _user != null;

  /// The last sign-in error, or null when there is none.
  String? get errorMessage => _errorMessage;

  /// Signs in and stores the profile [AuthService.signIn] returns.
  Future<void> signIn({required String email, required String password}) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final UserModel signedIn = await _auth.signIn(
        email: email,
        password: password,
      );
      // Drop a profile read started by the auth event during this call.
      _profileLoad++;
      _user = signedIn;
      _errorMessage = null;
      _markAuthKnown();
    } on AuthFailure catch (error) {
      _errorMessage = error.message;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Creates the account, then stores the profile after the document exists.
  ///
  /// [isRegistering] stays true until that store finishes. The auth listener
  /// must not read `users/{uid}` in the gap, or the screen would show
  /// [AppStrings.profileMissing] for a profile that is about to be written.
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _isRegistering = true;
    _isBusy = true;
    _errorMessage = null;
    // A read that already started must not apply its result after this.
    _profileLoad++;
    notifyListeners();
    try {
      // register writes the profile before it returns. The model is that
      // profile. We store it only now, after the write, not when the account
      // first appears.
      final UserModel created = await _auth.register(
        email: email,
        password: password,
        displayName: displayName,
      );
      _profileLoad++;
      _user = created;
      _errorMessage = null;
      _markAuthKnown();
    } on AuthFailure catch (error) {
      _profileLoad++;
      _user = null;
      _errorMessage = error.message;
      _markAuthKnown();
    } finally {
      _isRegistering = false;
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Ends the session. The profile document is left in Firestore.
  Future<void> signOut() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _auth.signOut();
      _profileLoad++;
      _user = null;
      _markAuthKnown();
    } on AuthFailure catch (error) {
      _errorMessage = error.message;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Clears [errorMessage] after the screen has shown it.
  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    notifyListeners();
  }

  /// Applies one auth event, except while [register] is running.
  Future<void> _onUserId(String? uid) async {
    // The account already exists and the profile may not. Do not read, and
    // do not set an error. register stores the profile when it finishes.
    if (_isRegistering) {
      return;
    }
    final int load = ++_profileLoad;
    if (uid == null) {
      _applySignedOut(load);
      return;
    }
    try {
      final UserModel loaded = await _auth.readUser(uid);
      if (_isRegistering || load != _profileLoad) {
        return;
      }
      _user = loaded;
      _errorMessage = null;
      _markAuthKnown();
      notifyListeners();
    } on AuthFailure catch (error) {
      if (_isRegistering || load != _profileLoad) {
        return;
      }
      // register or signIn already stored this profile. A late read must not
      // replace it with "profile missing".
      if (_user?.uid == uid) {
        return;
      }
      _user = null;
      _errorMessage = error.message;
      _markAuthKnown();
      notifyListeners();
    } catch (_) {
      if (_isRegistering || load != _profileLoad) {
        return;
      }
      if (_user?.uid == uid) {
        return;
      }
      _errorMessage = AppStrings.authFailed;
      _markAuthKnown();
      notifyListeners();
    }
  }

  /// Records that nobody is signed in, unless a newer load has started.
  void _applySignedOut(int load) {
    if (_isRegistering || load != _profileLoad) {
      return;
    }
    final bool hadUser = _user != null;
    _user = null;
    // A failed registration sets the error before the sign-out event arrives.
    // Clearing it here would hide that message.
    if (hadUser) {
      _errorMessage = null;
    }
    _markAuthKnown();
    notifyListeners();
  }

  /// The first check took too long. Leave the person signed out.
  ///
  /// The profile read that is still waiting is dropped, so it cannot sign
  /// them in a moment later or show a missing profile. The splash can leave.
  /// A sign-in after this still works, because it uses a new load number.
  void _onAuthCheckTimeout() {
    _authCheckTimer = null;
    if (_isAuthKnown || _isRegistering) {
      return;
    }
    _profileLoad++;
    _user = null;
    _errorMessage = null;
    _markAuthKnown();
    notifyListeners();
  }

  /// Records that the splash can leave, and stops [authCheckTimeout].
  void _markAuthKnown() {
    _isAuthKnown = true;
    _authCheckTimer?.cancel();
    _authCheckTimer = null;
  }

  /// The auth stream failed. This is not a missing profile.
  void _onListenError() {
    if (_isRegistering) {
      return;
    }
    _errorMessage = AppStrings.authFailed;
    _markAuthKnown();
    notifyListeners();
  }

  @override
  void dispose() {
    // cancel stops the listener and the splash timer. Without it, a disposed
    // provider would still react to sign-in changes.
    _authCheckTimer?.cancel();
    _subscription.cancel();
    super.dispose();
  }
}
