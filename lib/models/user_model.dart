import 'package:hidden_places_travel_app/models/utc_time.dart';

/// One person stored at `users/{uid}` in Firestore.
///
/// The document id is the Firebase user id. [toMap] does not repeat it,
/// because the id is already the document path. [fromMap] receives that id
/// separately.
///
/// [createdAt] is saved with [formatUtcTimestamp], for example
/// `2026-11-29T12:00:00.000000Z`. The model stays plain Dart, with no Firebase
/// types. Firestore stores that text as written.
class UserModel {
  /// Creates a user. [role] must be [roleUser] or [roleAdmin].
  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    required DateTime createdAt,
  }) : createdAt = createdAt.toUtc(),
       assert(
         role == roleUser || role == roleAdmin,
         'Role must be user or admin.',
       );

  /// Stored on a new account. Only the Firebase console may change it.
  static const String roleUser = 'user';

  /// Set by hand in the Firebase console. The app never writes this value.
  static const String roleAdmin = 'admin';

  /// Firebase Authentication user id, and the Firestore document id.
  final String uid;

  /// Sign-in email.
  final String email;

  /// Name shown on the places this person adds.
  final String displayName;

  /// Either [roleUser] or [roleAdmin].
  final String role;

  /// Moment the account document was created, in UTC.
  final DateTime createdAt;

  /// True when this person may moderate places.
  bool get isAdmin => role == roleAdmin;

  /// Builds the document fields to save.
  ///
  /// The map keys are the Firestore field names.
  Map<String, Object?> toMap() {
    return <String, Object?>{
      'email': email,
      'displayName': displayName,
      'role': role,
      'createdAt': formatUtcTimestamp(createdAt),
    };
  }

  /// Reads a user document. [uid] is the document id, not a field in [map].
  ///
  /// Throws [FormatException] when a field is missing or the role is unknown.
  /// An unknown role must not be treated as an admin.
  factory UserModel.fromMap(String uid, Map<String, Object?> map) {
    final String role = _requireText(map, 'role');
    if (role != roleUser && role != roleAdmin) {
      throw FormatException('Unknown user role.');
    }
    return UserModel(
      uid: uid,
      email: _requireText(map, 'email'),
      displayName: _requireText(map, 'displayName'),
      role: role,
      createdAt: _requireDate(map, 'createdAt'),
    );
  }
}

/// Reads a non-empty string field.
String _requireText(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('User field $key is missing.');
  }
  return value;
}

/// Reads a date stored as UTC text or as a [DateTime].
DateTime _requireDate(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value is DateTime) {
    return value.toUtc();
  }
  if (value is String) {
    // parseUtcTimestamp throws FormatException when the text is not a date.
    return parseUtcTimestamp(value);
  }
  throw FormatException('User field $key is missing.');
}
