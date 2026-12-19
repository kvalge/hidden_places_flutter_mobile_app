import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';

/// A local-cache failure with a message that can be shown to the user.
class CacheFailure implements Exception {
  /// Creates a failure whose [message] is plain English.
  CacheFailure(this.message);

  /// Text for a [SnackBar] or an [ErrorView].
  final String message;

  @override
  String toString() => message;
}

/// Stores the approved places on the phone so Home can open without a network.
///
/// Screens do not call sqflite. A provider calls this service. The table holds
/// the same fields as a Firestore place, including [PlaceModel.country] and
/// [PlaceModel.area].
class LocalCacheService {
  /// Opens the database on the first call and reuses it after that.
  LocalCacheService();

  /// Schema version stored in the database file.
  ///
  /// Raise this when the table changes, and add the matching step in
  /// [_onUpgrade]. Do not drop the table in an upgrade.
  static const int schemaVersion = 1;

  static const String _table = 'places';
  static const String _fileName = 'hidden_corners.db';

  /// One open in progress, or the already opened database.
  ///
  /// Kept so two callers do not open the file at the same time.
  Future<Database>? _opening;

  /// Replaces the cached places with [places].
  ///
  /// The delete and the inserts run in one transaction. A transaction is a
  /// group of statements that succeed or fail together. If an insert fails,
  /// SQLite undoes the delete as well, so the file never holds a mix of old
  /// and new rows. An empty [places] list clears the cache. That is a
  /// successful save, not an error.
  Future<void> saveAll(List<PlaceModel> places) async {
    try {
      final Database database = await _open();
      await database.transaction((Transaction txn) async {
        await txn.delete(_table);
        for (final PlaceModel place in places) {
          await txn.insert(_table, _row(place));
        }
      });
    } on CacheFailure {
      rethrow;
    } catch (_) {
      throw CacheFailure(AppStrings.cacheSaveFailed);
    }
  }

  /// Returns every cached place.
  ///
  /// An empty table is a normal result: the phone has not saved any places
  /// yet, or the last save stored an empty list. That returns an empty list
  /// instead of an error.
  Future<List<PlaceModel>> loadAll() async {
    try {
      final Database database = await _open();
      final List<Map<String, Object?>> rows = await database.query(_table);
      if (rows.isEmpty) {
        return const <PlaceModel>[];
      }
      final List<PlaceModel> places = <PlaceModel>[];
      for (final Map<String, Object?> row in rows) {
        places.add(_placeFromRow(row));
      }
      return places;
    } on CacheFailure {
      rethrow;
    } catch (_) {
      throw CacheFailure(AppStrings.cacheLoadFailed);
    }
  }

  /// Opens the database file, or returns the open that is already running.
  Future<Database> _open() {
    final Future<Database>? existing = _opening;
    if (existing != null) {
      return existing;
    }
    final Future<Database> opening = _openNew();
    _opening = opening;
    return opening;
  }

  /// Creates or opens `hidden_corners.db` and applies the schema version.
  Future<Database> _openNew() async {
    try {
      // getDatabasesPath is the app's private database directory on Android.
      final String directory = await getDatabasesPath();
      return await openDatabase(
        '$directory/$_fileName',
        version: schemaVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    } catch (_) {
      // Forget the failed open so a later call can try again.
      _opening = null;
      throw CacheFailure(AppStrings.cacheOpenFailed);
    }
  }

  /// Runs for a new database file. [version] is [schemaVersion].
  Future<void> _onCreate(Database db, int version) async {
    if (version >= 1) {
      await _createPlacesTable(db);
    }
  }

  /// Runs when the file's version is older than [schemaVersion].
  ///
  /// Each step upgrades one version. A later step must change the table in
  /// place, for example with `ALTER TABLE`. Dropping the table would delete
  /// the cached places.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (int version = oldVersion + 1; version <= newVersion; version++) {
      switch (version) {
        case 1:
          await _createPlacesTable(db);
      }
    }
  }

  /// Creates the places table. [imageUrls] is one text column of JSON because
  /// SQLite has no list type. [createdAt] and [updatedAt] are text, the same
  /// fixed-length UTC form that [PlaceModel.toMap] writes to Firestore.
  Future<void> _createPlacesTable(Database db) async {
    await db.execute(
      'CREATE TABLE $_table ('
      'id TEXT PRIMARY KEY, '
      'name TEXT NOT NULL, '
      'country TEXT NOT NULL, '
      'area TEXT NOT NULL, '
      'description TEXT NOT NULL, '
      'howToGetThere TEXT NOT NULL, '
      'extraInfo TEXT NOT NULL, '
      'latitude REAL NOT NULL, '
      'longitude REAL NOT NULL, '
      'imageUrls TEXT NOT NULL, '
      'authorId TEXT NOT NULL, '
      'authorName TEXT NOT NULL, '
      'status TEXT NOT NULL, '
      'createdAt TEXT NOT NULL, '
      'updatedAt TEXT NOT NULL'
      ')',
    );
  }

  /// One table row. Dates stay as the text from [PlaceModel.toMap].
  Map<String, Object?> _row(PlaceModel place) {
    final Map<String, Object?> row = Map<String, Object?>.of(place.toMap());
    row['id'] = place.id;
    // jsonEncode writes the list as text, for example ["https://..."].
    row['imageUrls'] = jsonEncode(place.imageUrls);
    return row;
  }

  /// Reads one row back into a [PlaceModel].
  ///
  /// [jsonDecode] turns the image text back into a list. [PlaceModel.fromMap]
  /// reads the date text with the same parser as a Firestore document.
  PlaceModel _placeFromRow(Map<String, Object?> row) {
    final Object? rawId = row['id'];
    if (rawId is! String || rawId.isEmpty) {
      throw const FormatException('Cached place id is missing.');
    }
    final Object? rawUrls = row['imageUrls'];
    if (rawUrls is! String) {
      throw const FormatException('Cached place imageUrls is missing.');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(rawUrls);
    } on FormatException {
      throw const FormatException('Cached place imageUrls is missing.');
    }
    final Map<String, Object?> fields = Map<String, Object?>.of(row);
    fields.remove('id');
    fields['imageUrls'] = decoded;
    return PlaceModel.fromMap(rawId, fields);
  }
}
