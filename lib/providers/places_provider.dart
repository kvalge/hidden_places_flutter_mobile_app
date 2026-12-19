import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';
import 'package:hidden_places_travel_app/models/place_query_result.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';
import 'package:hidden_places_travel_app/services/image_upload_service.dart';
import 'package:hidden_places_travel_app/services/local_cache_service.dart';
import 'package:hidden_places_travel_app/services/location_service.dart';
import 'package:hidden_places_travel_app/services/place_repository.dart';

/// Holds the approved places for Home, including search and the country filter.
///
/// A [ChangeNotifier] tells listening screens to build again when
/// [notifyListeners] runs. Home calls this provider. This provider calls
/// [PlaceRepository], [LocalCacheService], [ImageUploadService] and
/// [LocationService]. Home does not call Firestore, sqflite, Cloudinary or GPS.
class PlacesProvider extends ChangeNotifier {
  /// Creates a provider and follows [_auth].
  ///
  /// The places listen starts only after someone is signed in, and stops when
  /// they sign out. Firestore allows a places read only for a signed-in user,
  /// so listening at startup would fail with permission denied.
  PlacesProvider({
    required this._auth,
    PlaceRepository? repository,
    LocalCacheService? cache,
    ImageUploadService? images,
    LocationService? location,
  }) : _repository = repository ?? PlaceRepository(),
       _cache = cache ?? LocalCacheService(),
       _images = images ?? ImageUploadService(),
       _location = location ?? LocationService() {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthProvider _auth;

  /// How long to wait for the first snapshot before treating the phone as offline.
  static const Duration firstSnapshotTimeout = Duration(seconds: 5);

  final PlaceRepository _repository;
  final LocalCacheService _cache;
  final ImageUploadService _images;
  final LocationService _location;

  StreamSubscription<PlaceQueryResult>? _subscription;
  StreamSubscription<PlaceQueryResult>? _mineSubscription;
  Timer? _firstSnapshotTimer;
  Completer<void>? _refreshDone;

  /// Each new listen gets the next number.
  ///
  /// A snapshot from a listen that was just cancelled must not finish the
  /// refresh that replaced it.
  int _listenGeneration = 0;

  /// Every approved place currently shown before search and country filtering.
  List<PlaceModel> _places = <PlaceModel>[];

  /// Places added by the signed-in person, newest first. Cleared on sign-out.
  List<PlaceModel> _myPlaces = <PlaceModel>[];

  /// Bumps each time the "my places" listen starts, so a cancelled listen
  /// cannot fill the list after logout.
  int _mineGeneration = 0;

  bool _myPlacesLoading = true;
  String? _myPlacesError;

  String _search = '';

  /// Null means every country. A name keeps only places from that country.
  String? _country;

  bool _isLoading = true;
  bool _isOffline = false;
  bool _listening = false;
  bool _disposed = false;
  bool _sawSnapshot = false;
  String? _errorMessage;

  /// Places added by the signed-in person, newest [PlaceModel.createdAt] first.
  List<PlaceModel> get myPlaces => List<PlaceModel>.unmodifiable(_myPlaces);

  /// True until the first "my places" snapshot has been handled.
  bool get isMyPlacesLoading => _myPlacesLoading;

  /// A problem loading the signed-in person's places, or null.
  String? get myPlacesError => _myPlacesError;

  /// Approved places that match [searchQuery] and [selectedCountry].
  ///
  /// Newest [PlaceModel.createdAt] comes first. The screen does not sort or
  /// filter again.
  List<PlaceModel> get places => _visible();

  /// True when at least one approved place is loaded, before search or country.
  bool get hasPlaces => _places.isNotEmpty;

  /// True until the first saved copy or server snapshot has been handled.
  bool get isLoading => _isLoading;

  /// True when the live list cannot be reached.
  ///
  /// Set when the stream fails, a snapshot is from the cache, or no snapshot
  /// arrives within [firstSnapshotTimeout]. Cleared by a fresh server snapshot.
  bool get isOffline => _isOffline;

  /// A load problem, or [AppStrings.placesInvalid] when one place was skipped.
  ///
  /// A skipped place does not by itself make [isOffline] true.
  String? get errorMessage => _errorMessage;

  /// Text typed in the search field. Matching uses a trimmed lower-case copy.
  String get searchQuery => _search;

  /// The chosen country, or null for all countries.
  String? get selectedCountry => _country;

  /// Starts the listen when the person is signed in, and stops it on sign-out.
  void _onAuthChanged() {
    if (_disposed) {
      return;
    }
    if (_auth.isSignedIn) {
      unawaited(_start());
      return;
    }
    _stop();
  }

  /// Loads the saved places, then listens. Does nothing until sign-in.
  Future<void> _start() async {
    if (_listening || _disposed || !_auth.isSignedIn) {
      return;
    }
    _listening = true;
    _sawSnapshot = false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    await _loadCache();
    // Sign-out during the cache read must not open a places query.
    if (_disposed || !_auth.isSignedIn) {
      _listening = false;
      return;
    }
    _listen();
    _listenMine();
    _firstSnapshotTimer?.cancel();
    _firstSnapshotTimer = Timer(firstSnapshotTimeout, _onFirstSnapshotTimeout);
  }

  /// Ends the places listen. The saved rows are left on disk.
  void _stop() {
    _listening = false;
    _firstSnapshotTimer?.cancel();
    _firstSnapshotTimer = null;
    _dropListen();
    _clearMine();
    _finishRefresh();
  }

  /// Stores the search text and rebuilds [places] from the list already in memory.
  void setSearch(String value) {
    _search = value;
    notifyListeners();
  }

  /// Keeps one country, or every country when [country] is null.
  ///
  /// The choice is applied in memory. It is not a Firestore query.
  void setCountry(String? country) {
    _country = country;
    notifyListeners();
  }

  /// The approved place [id] already loaded, or null.
  ///
  /// Home's list is only approved places. A pending place is not here.
  PlaceModel? placeInList(String id) {
    for (final PlaceModel place in _places) {
      if (place.id == id) {
        return place;
      }
    }
    return null;
  }

  /// Reads the device position for the add-place form.
  ///
  /// GPS does not use the network, so this still works when [isOffline] is
  /// true. Throws [LocationFailure]. The message covers GPS off, a denied
  /// permission, a permanently denied permission, and the 15 second timeout.
  Future<DeviceLocation> currentLocation() {
    return _location.currentLocation();
  }

  /// Uploads [images] and returns each photo link.
  ///
  /// An empty list returns an empty list and does not call Cloudinary, because
  /// a place may have no photos. Throws [ImageUploadFailure] when one photo
  /// fails. The form must not save the place after that throw.
  Future<List<String>> uploadPlaceImages(List<PendingPlaceImage> images) {
    return _images.uploadImages(images);
  }

  /// Saves [place] as a new document.
  ///
  /// The form sets the author, the pending status, and one moment for both
  /// times. This does not add the place to the Home list. Home only shows
  /// approved places. Throws [PlaceFailure] when the save fails.
  Future<PlaceModel> addPlace(PlaceModel place) {
    return _repository.addPlace(place);
  }

  /// Listens again for the signed-in person's places.
  ///
  /// Profile calls this from Retry. It does nothing until someone is signed in.
  void retryMyPlaces() {
    if (_disposed || !_auth.isSignedIn) {
      return;
    }
    _dropMine();
    _myPlacesLoading = true;
    _myPlacesError = null;
    notifyListeners();
    _listenMine();
  }

  /// Deletes the place document [id].
  ///
  /// Photos stay on Cloudinary. Throws [PlaceFailure] when the delete fails.
  /// The "my places" listen removes the row when Firestore confirms it.
  Future<void> deletePlace(String id) {
    return _repository.deletePlace(id);
  }

  /// Replaces [place]. The form keeps the author and the original created time.
  ///
  /// Status is pending again, so Home drops the place until an admin approves
  /// it. Throws [PlaceFailure] when the save fails.
  Future<void> updatePlace(PlaceModel place) {
    return _repository.updatePlace(place);
  }

  /// Loads [id] for the detail screen.
  ///
  /// The approved list is used first, so opening a card does not read
  /// Firestore again. An id that is not in the list, such as the author's
  /// own pending place or a pending place an admin opens, is read with
  /// [PlaceRepository.getPlace].
  Future<PlaceModel> loadPlace(String id) {
    final PlaceModel? known = placeInList(id);
    if (known != null) {
      return Future<PlaceModel>.value(known);
    }
    return _repository.getPlace(id);
  }

  /// Listens again.
  ///
  /// Pull-to-refresh waits on this future. It finishes when the first snapshot
  /// from the new listen arrives, when that listen fails, or after
  /// [firstSnapshotTimeout], whichever is first. [finally] finishes it on
  /// every other exit, so the spinner cannot stay up.
  Future<void> refresh() async {
    if (_disposed || !_auth.isSignedIn) {
      return;
    }
    final Completer<void> done = Completer<void>();
    // Five seconds is the longest pull-to-refresh may wait. A snapshot or an
    // error completes [done] sooner, and [finally] cancels this timer.
    final Timer timeout = Timer(firstSnapshotTimeout, () {
      if (_disposed || done.isCompleted) {
        return;
      }
      _isOffline = true;
      notifyListeners();
      done.complete();
    });
    try {
      // The previous listen is cancelled before the new one starts.
      _dropListen();
      if (_disposed || !_auth.isSignedIn) {
        return;
      }
      _refreshDone = done;
      _listen();
      await done.future;
    } catch (_) {
      // A thrown error still ends the wait. The saved list stays on screen.
      if (!_disposed && !done.isCompleted) {
        _isOffline = true;
        _errorMessage = AppStrings.placesLoadFailed;
        notifyListeners();
      }
    } finally {
      timeout.cancel();
      if (!done.isCompleted) {
        done.complete();
      }
      if (identical(_refreshDone, done)) {
        _refreshDone = null;
      }
    }
  }

  /// Stops the current places listen.
  ///
  /// [StreamSubscription.cancel] is not awaited. On this stream that future
  /// can stay pending, and waiting for it left the refresh spinner up forever.
  void _dropListen() {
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

  @override
  void dispose() {
    // cancel stops the listener. Without it, a disposed provider would still
    // react to place changes and call notifyListeners.
    _disposed = true;
    _auth.removeListener(_onAuthChanged);
    _stop();
    super.dispose();
  }

  /// Shows the sqflite copy. A failure here does not stop the live listen.
  Future<void> _loadCache() async {
    try {
      final List<PlaceModel> saved = _sorted(await _cache.loadAll());
      if (_disposed || !_auth.isSignedIn) {
        return;
      }
      _places = saved;
    } on CacheFailure catch (error) {
      if (_disposed || !_auth.isSignedIn) {
        return;
      }
      _errorMessage = error.message;
    } catch (_) {
      // Any other failure must not escape. _start still opens the live listens.
      if (_disposed || !_auth.isSignedIn) {
        return;
      }
      _errorMessage = AppStrings.placesLoadFailed;
    }
    if (_disposed || !_auth.isSignedIn) {
      return;
    }
    // The saved copy is the first data. Home can leave the spinner now,
    // even when the live snapshot has not arrived yet.
    _isLoading = false;
    notifyListeners();
  }

  /// Subscribes to the signed-in person's places. Does nothing when signed out.
  void _listenMine() {
    if (_disposed || !_auth.isSignedIn) {
      return;
    }
    final int generation = ++_mineGeneration;
    _mineSubscription = _repository.watchByAuthor().listen(
      (PlaceQueryResult result) {
        if (_disposed || generation != _mineGeneration || !_auth.isSignedIn) {
          return;
        }
        _onMineResult(result);
      },
      onError: (Object _) {
        if (_disposed || generation != _mineGeneration || !_auth.isSignedIn) {
          return;
        }
        _myPlacesError = AppStrings.placesLoadFailed;
        _myPlacesLoading = false;
        notifyListeners();
      },
    );
  }

  /// Applies one "my places" snapshot and sorts it newest first.
  void _onMineResult(PlaceQueryResult result) {
    if (result.hasError && result.errorMessage != AppStrings.placesInvalid) {
      _myPlacesError = result.errorMessage;
      _myPlacesLoading = false;
      notifyListeners();
      return;
    }
    _myPlaces = _sorted(result.places);
    _myPlacesError = result.errorMessage;
    _myPlacesLoading = false;
    notifyListeners();
  }

  /// Stops the "my places" listen without clearing the rows.
  void _dropMine() {
    _mineGeneration++;
    final StreamSubscription<PlaceQueryResult>? previous = _mineSubscription;
    _mineSubscription = null;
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

  /// Stops the "my places" listen and forgets the rows.
  ///
  /// Sign-out calls this so the next person on this phone cannot see the
  /// previous person's places.
  void _clearMine() {
    _dropMine();
    _myPlaces = <PlaceModel>[];
    _myPlacesError = null;
    _myPlacesLoading = true;
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Subscribes to approved places. Errors inside the stream arrive as results.
  void _listen() {
    final int generation = ++_listenGeneration;
    _subscription = _repository.watchApproved().listen(
      (PlaceQueryResult result) {
        // Ignore a late event from the listen [_dropListen] just stopped.
        if (_disposed || generation != _listenGeneration) {
          return;
        }
        _onResult(result);
      },
      onError: (Object _) {
        if (_disposed || generation != _listenGeneration) {
          return;
        }
        _markSnapshotArrived();
        _isOffline = true;
        _errorMessage = AppStrings.placesLoadFailed;
        notifyListeners();
        _finishRefresh();
      },
    );
  }

  /// Applies one snapshot. A cached or failed snapshot does not replace sqflite.
  void _onResult(PlaceQueryResult result) {
    if (_disposed || !_auth.isSignedIn) {
      return;
    }
    _markSnapshotArrived();
    // A cached snapshot, including an empty one, must not replace the saved
    // list. Offline Firestore can emit that before the server answers.
    if (result.isFromCache) {
      _isOffline = true;
      notifyListeners();
      _finishRefresh();
      return;
    }
    // A listen failure has an error and no places. A skipped document uses
    // placesInvalid and still has the places that could be read.
    if (result.hasError && result.errorMessage != AppStrings.placesInvalid) {
      _isOffline = true;
      _errorMessage = result.errorMessage;
      notifyListeners();
      _finishRefresh();
      return;
    }
    _places = _sorted(result.places);
    _isOffline = false;
    _errorMessage = result.errorMessage;
    notifyListeners();
    // Save only a fresh server snapshot with no error. An empty list from the
    // server is a real empty list and may replace the saved copy.
    if (result.errorMessage == null) {
      unawaited(_save(_places));
    }
    _finishRefresh();
  }

  /// No snapshot yet. Keep the saved places and show the phone as offline.
  void _onFirstSnapshotTimeout() {
    if (_disposed || _sawSnapshot) {
      return;
    }
    _isOffline = true;
    notifyListeners();
  }

  /// Stops the first-snapshot wait. One snapshot, cached or live, is enough.
  void _markSnapshotArrived() {
    _sawSnapshot = true;
    _firstSnapshotTimer?.cancel();
    _firstSnapshotTimer = null;
  }

  /// Writes [places] and reports a database failure without hiding the list.
  Future<void> _save(List<PlaceModel> places) async {
    try {
      await _cache.saveAll(places);
    } on CacheFailure catch (error) {
      if (_disposed) {
        return;
      }
      _errorMessage = error.message;
      notifyListeners();
    }
  }

  /// Newest [PlaceModel.createdAt] first. Firestore is not asked to sort.
  List<PlaceModel> _sorted(List<PlaceModel> places) {
    final List<PlaceModel> copy = List<PlaceModel>.of(places);
    copy.sort(
      (PlaceModel a, PlaceModel b) => b.createdAt.compareTo(a.createdAt),
    );
    return copy;
  }

  /// Search and country are both applied here, on the list already loaded.
  List<PlaceModel> _visible() {
    final String query = _search.trim().toLowerCase();
    return _places.where((PlaceModel place) {
      if (_country != null && place.country != _country) {
        return false;
      }
      if (query.isEmpty) {
        return true;
      }
      final String name = place.name.toLowerCase();
      final String area = place.area.toLowerCase();
      return name.contains(query) || area.contains(query);
    }).toList();
  }

  /// Lets [refresh] return after this snapshot has been handled.
  void _finishRefresh() {
    final Completer<void>? done = _refreshDone;
    _refreshDone = null;
    if (done != null && !done.isCompleted) {
      done.complete();
    }
  }
}
