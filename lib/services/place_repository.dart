import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';
import 'package:hidden_places_travel_app/models/place_query_result.dart';
import 'package:hidden_places_travel_app/models/utc_time.dart';
import 'package:hidden_places_travel_app/services/firestore_values.dart';

/// A place load or save failure with a message that can be shown to the user.
class PlaceFailure implements Exception {
  /// Creates a failure whose [message] is plain English.
  PlaceFailure(this.message);

  /// Text for a [SnackBar] or an [ErrorView].
  final String message;

  @override
  String toString() => message;
}

/// Reads and writes `places/{placeId}`.
///
/// Screens do not call Firestore. A provider calls this repository.
/// Queries do not use `orderBy`. The provider sorts the list in Dart, so
/// Firestore does not need a composite index.
class PlaceRepository {
  /// Creates a repository that uses the running Firestore and Auth apps.
  PlaceRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const String _places = 'places';

  /// How long a write may take before the user sees a timeout message.
  static const Duration writeTimeout = Duration(seconds: 10);

  /// Approved places for the Home screen.
  ///
  /// The `status == approved` filter is required by the security rules.
  /// Without it, Firestore rejects the whole query.
  Stream<PlaceQueryResult> watchApproved() {
    return _watch(
      _collection().where('status', isEqualTo: PlaceStatus.approved.name),
    );
  }

  /// Every place added by the signed-in user, including pending and rejected.
  ///
  /// The filter is that user's id, not an id passed in by the caller. The
  /// security rules allow this query only when `authorId` is `request.auth.uid`.
  Stream<PlaceQueryResult> watchByAuthor() {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream<PlaceQueryResult>.value(
        PlaceQueryResult.failure(AppStrings.notSignedIn, isFromCache: false),
      );
    }
    return _watch(_collection().where('authorId', isEqualTo: uid));
  }

  /// Places an admin has not reviewed yet.
  ///
  /// The rules allow this query only for an admin. A signed-in user who is
  /// not an admin is rejected, because the query is not limited to their own
  /// places or to approved places.
  Stream<PlaceQueryResult> watchPending() {
    return _watch(
      _collection().where('status', isEqualTo: PlaceStatus.pending.name),
    );
  }

  /// Saves a new place and returns it with the generated document id.
  Future<PlaceModel> addPlace(PlaceModel place) async {
    final DocumentReference<Map<String, dynamic>> doc = _collection().doc();
    final PlaceModel saved;
    try {
      // Reading the map back checks the fields before they are sent.
      saved = PlaceModel.fromMap(doc.id, place.toMap());
    } on FormatException {
      throw PlaceFailure(AppStrings.placesInvalid);
    }
    await _write(
      () => doc.set(saved.toMap()),
      failureMessage: AppStrings.placeSaveFailed,
    );
    return saved;
  }

  /// Replaces the fields of an existing place. The document id is [place.id].
  Future<void> updatePlace(PlaceModel place) async {
    await _write(
      () => _collection().doc(place.id).set(place.toMap()),
      failureMessage: AppStrings.placeSaveFailed,
    );
  }

  /// Sets only the status and the updated time.
  ///
  /// The other fields stay as they are. An admin uses this to approve or reject.
  Future<void> setStatus(String id, PlaceStatus status) async {
    await _write(
      () => _collection().doc(id).update(<String, Object?>{
        'status': status.name,
        'updatedAt': formatUtcTimestamp(DateTime.now()),
      }),
      failureMessage: AppStrings.placeSaveFailed,
    );
  }

  /// Deletes the place document. Cloudinary photos are left in place.
  Future<void> deletePlace(String id) async {
    await _write(
      () => _collection().doc(id).delete(),
      failureMessage: AppStrings.placeDeleteFailed,
    );
  }

  /// Reads one place. Throws [PlaceFailure] when it is missing or unreadable.
  Future<PlaceModel> getPlace(String id) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await _collection().doc(id).get();
      final Map<String, dynamic>? data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw PlaceFailure(AppStrings.placeNotFound);
      }
      try {
        return PlaceModel.fromMap(id, firestoreObjectMap(data));
      } on FormatException {
        throw PlaceFailure(AppStrings.placesInvalid);
      }
    } on PlaceFailure {
      rethrow;
    } on FirebaseException catch (error) {
      throw PlaceFailure(_messageForCode(error.code));
    } catch (_) {
      throw PlaceFailure(AppStrings.placesLoadFailed);
    }
  }

  CollectionReference<Map<String, dynamic>> _collection() {
    return _firestore.collection(_places);
  }

  /// Listens to [query] and turns each snapshot, and each later error, into
  /// a [PlaceQueryResult].
  ///
  /// `includeMetadataChanges` makes Firestore emit again when [isFromCache]
  /// changes, even if the place list is the same. A try/catch around
  /// `snapshots()` would not see those later errors. `await for` receives
  /// them, and this method yields a result with a readable message instead
  /// of letting the error escape.
  Stream<PlaceQueryResult> _watch(Query<Map<String, dynamic>> query) async* {
    try {
      await for (final QuerySnapshot<Map<String, dynamic>> snapshot
          in query.snapshots(includeMetadataChanges: true)) {
        yield _readSnapshot(snapshot);
      }
    } on FirebaseException catch (error) {
      yield PlaceQueryResult.failure(
        _messageForCode(error.code),
        isFromCache: false,
      );
    } catch (_) {
      yield PlaceQueryResult.failure(
        AppStrings.placesLoadFailed,
        isFromCache: false,
      );
    }
  }

  /// Builds a result from one snapshot.
  ///
  /// A document [PlaceModel.fromMap] cannot read is skipped. The other places
  /// are still returned, with [AppStrings.placesInvalid] set. The stream keeps
  /// listening for the next snapshot.
  PlaceQueryResult _readSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final bool isFromCache = snapshot.metadata.isFromCache;
    final List<PlaceModel> places = <PlaceModel>[];
    var skippedOne = false;
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      try {
        places.add(PlaceModel.fromMap(doc.id, firestoreObjectMap(doc.data())));
      } on FormatException {
        // One bad document must not hide the places that could be read.
        skippedOne = true;
      }
    }
    return PlaceQueryResult(
      places: places,
      isFromCache: isFromCache,
      errorMessage: skippedOne ? AppStrings.placesInvalid : null,
    );
  }

  /// Runs a write and turns a timeout or a Firebase error into [PlaceFailure].
  Future<void> _write(
    Future<void> Function() action, {
    required String failureMessage,
  }) async {
    try {
      await action().timeout(writeTimeout);
    } on TimeoutException {
      throw PlaceFailure(AppStrings.placeSaveTimeout);
    } on FirebaseException catch (error) {
      throw PlaceFailure(_messageForCode(error.code, fallback: failureMessage));
    } catch (_) {
      throw PlaceFailure(failureMessage);
    }
  }

  /// Turns a Firebase error code into a sentence.
  String _messageForCode(String code, {String? fallback}) {
    switch (code) {
      case 'permission-denied':
        return AppStrings.placePermissionDenied;
      case 'unavailable':
      case 'network-request-failed':
        return AppStrings.noNetwork;
      default:
        return fallback ?? AppStrings.placesLoadFailed;
    }
  }
}
