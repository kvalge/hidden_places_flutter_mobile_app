import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/models/user_model.dart';
import 'package:hidden_places_travel_app/services/firestore_values.dart';

/// A sign-in or profile failure with a message that can be shown to the user.
class AuthFailure implements Exception {
  /// Creates a failure whose [message] is plain English.
  AuthFailure(this.message);

  /// Text for a [SnackBar] or an [ErrorView].
  final String message;

  @override
  String toString() => message;
}

/// Email sign-in and the `users/{uid}` document.
///
/// Screens do not call Firebase. A provider calls this service, and this
/// service calls Firebase Authentication and Firestore.
class AuthService {
  /// Creates a service that uses the running Firebase app.
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static const String _users = 'users';

  /// Emits the signed-in user id, or null after sign-out.
  ///
  /// Firebase keeps the session on the phone. This stream also emits that
  /// saved user when the app starts, so the person does not sign in again.
  Stream<String?> watchUserId() {
    return _auth.authStateChanges().map((User? user) => user?.uid);
  }

  /// Creates the account, then the profile document with role `user`.
  ///
  /// If the document cannot be saved, the new account is deleted so the same
  /// email can be registered again. If that delete also fails, the error tells
  /// the person the account is stuck and they should try signing in.
  Future<UserModel> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final String trimmedEmail = email.trim();
    final String trimmedName = displayName.trim();
    if (trimmedEmail.isEmpty || trimmedName.isEmpty || password.isEmpty) {
      throw AuthFailure(AppStrings.requiredField);
    }

    // createUserWithEmailAndPassword signs the new user in immediately.
    final User user = await _createAccount(trimmedEmail, password);
    final UserModel model = UserModel(
      uid: user.uid,
      email: trimmedEmail,
      displayName: trimmedName,
      role: UserModel.roleUser,
      createdAt: DateTime.now(),
    );

    try {
      await _firestore.collection(_users).doc(user.uid).set(model.toMap());
    } catch (_) {
      // The account exists and the profile does not. Remove the account
      // before reporting the error, so registration is not left half done.
      await _deleteNewAccount(user);
      throw AuthFailure(AppStrings.registrationProfileFailed);
    }
    return model;
  }

  /// Signs in with email and password and reads the profile document.
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final String? uid = credential.user?.uid;
      if (uid == null) {
        throw AuthFailure(AppStrings.authFailed);
      }
      return await readUser(uid);
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForCode(error.code));
    } catch (_) {
      throw AuthFailure(AppStrings.authFailed);
    }
  }

  /// Ends the session. The profile document is left in place.
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForCode(error.code));
    } catch (_) {
      throw AuthFailure(AppStrings.authFailed);
    }
  }

  /// Reads `users/{uid}`.
  ///
  /// A missing document or a document [UserModel.fromMap] cannot read becomes
  /// an [AuthFailure]. The exception from the model does not reach the screen.
  Future<UserModel> readUser(String uid) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot = await _firestore
          .collection(_users)
          .doc(uid)
          .get();
      final Map<String, dynamic>? data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw AuthFailure(AppStrings.profileMissing);
      }
      try {
        return UserModel.fromMap(uid, firestoreObjectMap(data));
      } on FormatException {
        throw AuthFailure(AppStrings.profileInvalid);
      }
    } on AuthFailure {
      rethrow;
    } on FirebaseException catch (error) {
      throw AuthFailure(_messageForCode(error.code));
    } catch (_) {
      throw AuthFailure(AppStrings.profileInvalid);
    }
  }

  /// Creates the Authentication user and returns it.
  Future<User> _createAccount(String email, String password) async {
    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);
      final User? user = credential.user;
      if (user == null) {
        throw AuthFailure(AppStrings.authFailed);
      }
      return user;
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForCode(error.code));
    } catch (_) {
      throw AuthFailure(AppStrings.authFailed);
    }
  }

  /// Deletes an account whose profile document was not saved.
  ///
  /// Throws [AuthFailure] when the delete fails. The person is signed out
  /// first when that is still possible, so the app does not stay on the
  /// broken session.
  Future<void> _deleteNewAccount(User user) async {
    try {
      await user.delete();
    } catch (_) {
      await _signOutQuietly();
      throw AuthFailure(AppStrings.registrationCleanupFailed);
    }
  }

  /// Signs out and ignores a second failure.
  ///
  /// The caller still throws [AuthFailure] with the cleanup message.
  Future<void> _signOutQuietly() async {
    try {
      await _auth.signOut();
    } catch (_) {
      return;
    }
  }

  /// Turns a Firebase error code into a sentence.
  ///
  /// `invalid-credential` is used when Firebase will not say whether the email
  /// or the password was wrong. The older codes are still mapped on their own.
  String _messageForCode(String code) {
    switch (code) {
      case 'wrong-password':
        return AppStrings.wrongPassword;
      case 'user-not-found':
        return AppStrings.unknownUser;
      case 'invalid-credential':
        return AppStrings.wrongEmailOrPassword;
      case 'email-already-in-use':
        return AppStrings.duplicateEmail;
      case 'invalid-email':
        return AppStrings.invalidEmail;
      case 'weak-password':
        return AppStrings.weakPassword;
      case 'network-request-failed':
        return AppStrings.noNetwork;
      case 'too-many-requests':
        return AppStrings.tooManyAttempts;
      case 'user-disabled':
        return AppStrings.accountDisabled;
      default:
        return AppStrings.authFailed;
    }
  }
}
