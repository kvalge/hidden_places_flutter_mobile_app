import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';
import 'package:hidden_places_travel_app/models/place_query_result.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';
import 'package:hidden_places_travel_app/services/place_repository.dart';

/// Holds the places that are waiting for an admin to review.
///
/// A [ChangeNotifier] tells the admin screen to build again when
/// [notifyListeners] runs. The screen calls this provider. This provider
/// calls [PlaceRepository]. The screen does not call Firestore.
///
/// The pending listen starts only when the signed-in person is an admin.
/// Sign-out stops it and clears the list, so the next person on this phone
/// cannot see those places. Approving a place does not copy it onto Home.
/// Home already listens to approved places, so the new status arrives there
/// on its own.
class AdminProvider extends ChangeNotifier {
  /// Creates a provider and follows [_auth].
  AdminProvider({required this._auth, PlaceRepository? repository})
    : _repository = repository ?? PlaceRepository() {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthProvider _auth;
  final PlaceRepository _repository;

  StreamSubscription<PlaceQueryResult>? _subscription;

  /// Bumps each time the pending listen starts, so a cancelled listen cannot
  /// fill the list after logout.
  int _generation = 0;

  List<PlaceModel> _pending = <PlaceModel>[];
  bool _loading = false;
  bool _listening = false;
  bool _disposed = false;
  String? _errorMessage;

  /// Pending places, oldest [PlaceModel.createdAt] first.
  List<PlaceModel> get pendingPlaces => List<PlaceModel>.unmodifiable(_pending);

  /// True until the first pending snapshot has been handled.
  bool get isLoading => _loading;

  /// A problem loading pending places, or null.
  String? get errorMessage => _errorMessage;

  /// Starts the listen for an admin, and stops it for everyone else.
  void _onAuthChanged() {
    if (_disposed) {
      return;
    }
    if (_auth.isSignedIn && (_auth.user?.isAdmin ?? false)) {
      _start();
      return;
    }
    _stop();
  }

  /// Subscribes to pending places. Does nothing unless the person is an admin.
  void _start() {
    if (_listening || _disposed) {
      return;
    }
    if (!_auth.isSignedIn || !(_auth.user?.isAdmin ?? false)) {
      return;
    }
    _listening = true;
    _loading = true;
    _errorMessage = null;
    notifyListeners();
    _listen();
  }

  /// Stops the pending listen and forgets the rows.
  void _stop() {
    _listening = false;
    _drop();
    _pending = <PlaceModel>[];
    _errorMessage = null;
    _loading = false;
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Listens again. The admin screen calls this from Retry.
  void retry() {
    if (_disposed || !_auth.isSignedIn || !(_auth.user?.isAdmin ?? false)) {
      return;
    }
    _drop();
    _listening = true;
    _loading = true;
    _errorMessage = null;
    notifyListeners();
    _listen();
  }

  /// Sets [id] to [status].
  ///
  /// Approve and reject both use this. Home is not updated here. Its approved
  /// listen receives the place after the status becomes approved.
  /// Throws [PlaceFailure] when the write fails.
  Future<void> setStatus(String id, PlaceStatus status) {
    return _repository.setStatus(id, status);
  }

  /// Deletes the pending place [id]. Photos stay on Cloudinary.
  ///
  /// Throws [PlaceFailure] when the delete fails.
  Future<void> deletePlace(String id) {
    return _repository.deletePlace(id);
  }

  /// Subscribes to pending places. Errors inside the stream arrive as results.
  void _listen() {
    final int generation = ++_generation;
    _subscription = _repository.watchPending().listen(
      (PlaceQueryResult result) {
        if (_disposed || generation != _generation || !_isAdmin) {
          return;
        }
        _onResult(result);
      },
      onError: (Object _) {
        if (_disposed || generation != _generation || !_isAdmin) {
          return;
        }
        _errorMessage = AppStrings.placesLoadFailed;
        _loading = false;
        notifyListeners();
      },
    );
  }

  /// Applies one pending snapshot and sorts it oldest first.
  void _onResult(PlaceQueryResult result) {
    if (result.hasError && result.errorMessage != AppStrings.placesInvalid) {
      _errorMessage = result.errorMessage;
      _loading = false;
      notifyListeners();
      return;
    }
    _pending = _oldestFirst(result.places);
    _errorMessage = result.errorMessage;
    _loading = false;
    notifyListeners();
  }

  /// True only while an admin is still signed in.
  bool get _isAdmin => _auth.isSignedIn && (_auth.user?.isAdmin ?? false);

  /// Stops the listen without clearing the rows.
  void _drop() {
    _generation++;
    final StreamSubscription<PlaceQueryResult>? previous = _subscription;
    _subscription = null;
    if (previous == null) {
      return;
    }
    unawaited(
      previous.cancel().then<void>(
        (void _) {},
        onError: (Object _, StackTrace _) {},
      ),
    );
  }

  /// Oldest created time first, so the longest-waiting place is at the top.
  List<PlaceModel> _oldestFirst(List<PlaceModel> places) {
    final List<PlaceModel> copy = List<PlaceModel>.from(places);
    copy.sort(
      (PlaceModel a, PlaceModel b) => a.createdAt.compareTo(b.createdAt),
    );
    return copy;
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_onAuthChanged);
    _stop();
    super.dispose();
  }
}
