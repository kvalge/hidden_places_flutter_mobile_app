import 'package:flutter/foundation.dart';

import 'package:hidden_places_travel_app/models/utc_time.dart';

/// Review state of a place.
///
/// The stored text is the enum name: `pending`, `approved` or `rejected`.
enum PlaceStatus {
  /// Waiting for an admin to check the place.
  pending,

  /// Visible on the Home screen.
  approved,

  /// Hidden from the Home screen. The author can still see it.
  rejected,
}

/// One place stored at `places/{placeId}` in Firestore.
///
/// The document id is [id]. [toMap] does not repeat it. [createdAt] and
/// [updatedAt] use [formatUtcTimestamp], the same fixed-length UTC text as a
/// user document. The constructor stores those moments in UTC, so a value read
/// back from the map matches the value that was saved.
class PlaceModel {
  /// Creates a place. Dates are stored in UTC. [imageUrls] is copied.
  PlaceModel({
    required this.id,
    required this.name,
    required this.country,
    required this.area,
    required this.description,
    required this.howToGetThere,
    required this.extraInfo,
    required this.latitude,
    required this.longitude,
    required List<String> imageUrls,
    required this.authorId,
    required this.authorName,
    required this.status,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : imageUrls = List<String>.unmodifiable(imageUrls),
       createdAt = createdAt.toUtc(),
       updatedAt = updatedAt.toUtc();

  /// Firestore document id.
  final String id;

  /// Short name of the place.
  final String name;

  /// Country chosen from the fixed dropdown list.
  final String country;

  /// Smaller area inside the country, such as a town or a region.
  final String area;

  /// What is special about the place.
  final String description;

  /// Directions for reaching the place.
  final String howToGetThere;

  /// Optional extra notes. An empty string means there are none.
  final String extraInfo;

  /// North–south position, from -90 to 90.
  final double latitude;

  /// East–west position, from -180 to 180.
  final double longitude;

  /// Cloudinary image addresses, at most five on the form. May be empty.
  final List<String> imageUrls;

  /// Firebase user id of the person who added the place.
  final String authorId;

  /// Name of that person, copied so the card does not need another read.
  final String authorName;

  /// `pending`, `approved` or `rejected`.
  final PlaceStatus status;

  /// Moment the place was first saved, in UTC.
  final DateTime createdAt;

  /// Moment the place was last saved, in UTC.
  final DateTime updatedAt;

  /// Builds the document fields to save.
  Map<String, Object?> toMap() {
    return <String, Object?>{
      'name': name,
      'country': country,
      'area': area,
      'description': description,
      'howToGetThere': howToGetThere,
      'extraInfo': extraInfo,
      'latitude': latitude,
      'longitude': longitude,
      'imageUrls': imageUrls,
      'authorId': authorId,
      'authorName': authorName,
      'status': status.name,
      'createdAt': formatUtcTimestamp(createdAt),
      'updatedAt': formatUtcTimestamp(updatedAt),
    };
  }

  /// Reads a place document. [id] is the document id, not a field in [map].
  ///
  /// Throws [FormatException] when a field is missing, a coordinate is outside
  /// its range, or the status text is unknown.
  factory PlaceModel.fromMap(String id, Map<String, Object?> map) {
    return PlaceModel(
      id: id,
      name: _requireText(map, 'name'),
      country: _requireText(map, 'country'),
      area: _requireText(map, 'area'),
      description: _requireText(map, 'description'),
      howToGetThere: _requireText(map, 'howToGetThere'),
      extraInfo: _requireString(map, 'extraInfo'),
      latitude: _requireCoordinate(map, 'latitude', minimum: -90, maximum: 90),
      longitude: _requireCoordinate(
        map,
        'longitude',
        minimum: -180,
        maximum: 180,
      ),
      imageUrls: _requireUrls(map),
      authorId: _requireText(map, 'authorId'),
      authorName: _requireText(map, 'authorName'),
      status: _requireStatus(map),
      createdAt: _requireDate(map, 'createdAt'),
      updatedAt: _requireDate(map, 'updatedAt'),
    );
  }

  @override
  bool operator ==(Object other) {
    // List equality checks identity, not the texts inside. listEquals compares
    // the addresses one by one, so two places with the same photos are equal.
    if (other is! PlaceModel) {
      return false;
    }
    return other.id == id &&
        other.name == name &&
        other.country == country &&
        other.area == area &&
        other.description == description &&
        other.howToGetThere == howToGetThere &&
        other.extraInfo == extraInfo &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        listEquals(other.imageUrls, imageUrls) &&
        other.authorId == authorId &&
        other.authorName == authorName &&
        other.status == status &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  // hashAll walks the image addresses, matching listEquals in ==.
  int get hashCode => Object.hash(
    id,
    name,
    country,
    area,
    description,
    howToGetThere,
    extraInfo,
    latitude,
    longitude,
    Object.hashAll(imageUrls),
    authorId,
    authorName,
    status,
    createdAt,
    updatedAt,
  );
}

/// Reads a non-empty string field.
String _requireText(Map<String, Object?> map, String key) {
  final String value = _requireString(map, key);
  if (value.trim().isEmpty) {
    throw FormatException('Place field $key is missing.');
  }
  return value;
}

/// Reads a string field. An empty string is allowed.
String _requireString(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value is! String) {
    throw FormatException('Place field $key is missing.');
  }
  return value;
}

/// Reads a coordinate stored as a number and checks its range.
double _requireCoordinate(
  Map<String, Object?> map,
  String key, {
  required double minimum,
  required double maximum,
}) {
  final Object? value = map[key];
  // Firestore may return a whole number as an int. num covers int and double.
  if (value is! num) {
    throw FormatException('Place field $key is missing.');
  }
  final double number = value.toDouble();
  if (number < minimum || number > maximum) {
    throw FormatException('Place field $key is out of range.');
  }
  return number;
}

/// Reads the list of image addresses. An empty list is allowed.
List<String> _requireUrls(Map<String, Object?> map) {
  final Object? value = map['imageUrls'];
  if (value is! List) {
    throw FormatException('Place field imageUrls is missing.');
  }
  final List<String> urls = <String>[];
  for (final Object? item in value) {
    if (item is! String) {
      throw FormatException('Place field imageUrls is missing.');
    }
    urls.add(item);
  }
  return urls;
}

/// Reads `pending`, `approved` or `rejected`.
PlaceStatus _requireStatus(Map<String, Object?> map) {
  final String value = _requireText(map, 'status');
  for (final PlaceStatus status in PlaceStatus.values) {
    if (status.name == value) {
      return status;
    }
  }
  throw FormatException('Unknown place status.');
}

/// Reads a date stored with [formatUtcTimestamp], or as a [DateTime].
DateTime _requireDate(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value is DateTime) {
    return value.toUtc();
  }
  if (value is String) {
    return parseUtcTimestamp(value);
  }
  throw FormatException('Place field $key is missing.');
}
