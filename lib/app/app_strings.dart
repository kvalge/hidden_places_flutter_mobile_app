/// Every string a person can read in the app.
///
/// Widgets use these constants. Later steps add the strings for each screen
/// here, instead of writing them inside the widget.
abstract final class AppStrings {
  /// Name of the app. Shown in the app bar and in the task switcher.
  static const String appTitle = 'Hidden Corners';

  /// Label of the button that loads the data again after an error.
  static const String retry = 'Retry';

  /// Shown when Firebase cannot start, usually because the config file is missing.
  static const String firebaseStartFailed =
      'Firebase did not start. Add google-services.json and rebuild the app.';

  /// Shown under a form field that was left empty.
  static const String requiredField = 'This field is required.';

  /// Shown when the email text is not in the form name@domain.
  static const String invalidEmail = 'Enter a valid email address.';

  /// Shown when a password has fewer than 8 characters.
  static const String passwordTooShort = 'Use at least 8 characters.';

  /// Shown when a password has no digit.
  static const String passwordNeedsDigit = 'Include at least one digit.';

  /// Shown when the confirmation password differs from the first password.
  static const String passwordMismatch = 'Passwords do not match.';

  /// Shown when a latitude is missing, not a number, or outside -90 to 90.
  static const String invalidLatitude = 'Enter a latitude from -90 to 90.';

  /// Shown when a longitude is missing, not a number, or outside -180 to 180.
  static const String invalidLongitude = 'Enter a longitude from -180 to 180.';

  /// Shown when Firebase says the password does not match the account.
  static const String wrongPassword = 'The password is incorrect.';

  /// Shown when Firebase says no account uses that email.
  static const String unknownUser = 'No account exists for that email.';

  /// Shown when Firebase hides whether the email or the password was wrong.
  static const String wrongEmailOrPassword =
      'The email or password is incorrect.';

  /// Shown when registration is attempted with an email that already exists.
  static const String duplicateEmail =
      'An account with that email already exists.';

  /// Shown when Firebase rejects the password as too weak.
  static const String weakPassword = 'Choose a stronger password.';

  /// Shown when the device has no connection to Firebase.
  static const String noNetwork =
      'You are offline. Check your connection and try again.';

  /// Shown after too many failed sign-in attempts.
  static const String tooManyAttempts =
      'Too many attempts. Wait a moment and try again.';

  /// Shown when an admin has disabled the account.
  static const String accountDisabled = 'This account has been disabled.';

  /// Shown for a sign-in or registration failure with no more specific message.
  static const String authFailed = 'Sign-in failed. Try again.';

  /// Shown when a places query needs a signed-in user and there is none.
  static const String notSignedIn = 'You are not signed in.';

  /// Shown when the profile document could not be saved and the new account was removed.
  static const String registrationProfileFailed =
      'The profile could not be saved. The new account was removed, so you can register again.';

  /// Shown when the profile could not be saved and the new account could not be removed.
  static const String registrationCleanupFailed =
      'The profile could not be saved, and the new account could not be removed. Try signing in. If that fails, use a different email.';

  /// Shown when the signed-in account has no users document.
  static const String profileMissing = 'This account has no profile.';

  /// Shown when the users document is missing a field or has a bad role.
  static const String profileInvalid =
      'This account profile could not be read.';

  /// Shown when a places stream or a single place cannot be loaded.
  static const String placesLoadFailed = 'The places could not be loaded.';

  /// Shown when a place document is missing a field or has a bad value.
  static const String placesInvalid = 'A place could not be read.';

  /// Shown when the requested place document does not exist.
  static const String placeNotFound = 'That place no longer exists.';

  /// Shown when a place cannot be saved for a reason other than a timeout.
  static const String placeSaveFailed = 'The place could not be saved.';

  /// Shown when a place cannot be deleted.
  static const String placeDeleteFailed = 'The place could not be deleted.';

  /// Shown when a write does not finish within 10 seconds.
  static const String placeSaveTimeout =
      'The request took too long. Check your connection and try again.';

  /// Shown when Firestore rejects a place write or read for this user.
  static const String placePermissionDenied =
      'You do not have permission to do that.';

  /// Reason when a photo file has no bytes.
  static const String imageUploadEmpty = 'the photo is empty';

  /// Reason when Cloudinary does not answer in time.
  static const String imageUploadTimeout = 'the request took too long';

  /// Reason when the phone cannot reach Cloudinary.
  static const String imageUploadOffline = 'there is no connection';

  /// Reason when Cloudinary answers with an error status.
  static const String imageUploadRejected = 'the server rejected the photo';

  /// Reason when a success response is not JSON.
  static const String imageUploadUnreadable =
      'the server sent an unreadable response';

  /// Reason when JSON has no photo link.
  static const String imageUploadNoUrl =
      'the server did not return a photo link';

  /// Shown when GPS (location services) is switched off on the device.
  static const String locationServicesOff =
      'Location is turned off. Turn on GPS and try again.';

  /// Shown when the user denies the location permission dialog.
  static const String locationPermissionDenied =
      'Location permission was denied.';

  /// Shown when the user has blocked location and the dialog will not appear.
  static const String locationPermissionDeniedForever =
      'Location permission is blocked for this app. Open the app settings and allow location.';

  /// Shown when no GPS fix arrives within 15 seconds.
  static const String locationTimeout =
      'No location arrived within 15 seconds. Try again.';

  /// Shown when the permission state cannot be read.
  static const String locationPermissionUnknown =
      'Location permission could not be determined. Try again.';

  /// Shown when the position cannot be read for any other reason.
  static const String locationFailed =
      'The location could not be read. Try again.';

  /// Shown when the local database file cannot be opened.
  static const String cacheOpenFailed = 'The saved places could not be opened.';

  /// Shown when replacing the cached places fails.
  static const String cacheSaveFailed =
      'The saved places could not be updated.';

  /// Shown when the cached places cannot be read.
  static const String cacheLoadFailed = 'The saved places could not be read.';

  /// Tooltip on the back arrow.
  static const String back = 'Back';

  /// Dismisses a confirmation dialog without changing anything.
  static const String cancel = 'Cancel';

  /// Label of the email field.
  static const String email = 'Email';

  /// Label of the password field.
  static const String password = 'Password';

  /// Label of the display name field on the register screen.
  static const String displayName = 'Display name';

  /// Label of the password confirmation field.
  static const String confirmPassword = 'Confirm password';

  /// Title of the login screen and the label of the sign-in button.
  static const String signIn = 'Sign in';

  /// Opens the register screen. The account is not created yet.
  static const String createAccount = 'Create account';

  /// Title of the register screen.
  static const String registerTitle = 'Create an account';

  /// Label of the button that ends the session.
  static const String logOut = 'Log out';

  /// Title of the log-out confirmation.
  static const String logOutTitle = 'Log out?';

  /// Explains what log out will do.
  static const String logOutMessage =
      'You will need to sign in again to see your places.';

  /// Title of the profile screen.
  static const String profile = 'Profile';

  /// Opens the add-place screen.
  static const String addPlace = 'Add place';

  /// Label of the home search field.
  static const String search = 'Search';

  /// Hint under the search label. Matching uses the name or the area.
  static const String searchHint = 'Name or area';

  /// Label of the country filter.
  static const String country = 'Country';

  /// Dropdown choice that clears the country filter.
  static const String allCountries = 'All countries';

  /// Empty home when nobody has an approved place.
  static const String noPlacesYet = 'No places yet';

  /// Empty profile when the signed-in person has not added a place.
  static const String noMyPlaces = 'You have no places yet.';

  /// Empty admin list when nothing is waiting for review.
  static const String noPlacesWaiting = 'No places are waiting for review.';

  /// Empty home when places exist but search or country hides them all.
  static const String noPlacesMatch = 'No places match your search';

  /// Slim banner at the top of home while the live list cannot be reached.
  static const String offlineBanner = 'You are offline. Showing saved places.';

  /// Opens the edit-place screen.
  static const String editPlace = 'Edit place';

  /// Title of the place detail screen before the place name is known.
  static const String placeDetail = 'Place';

  /// Status chip for a place that is waiting for review.
  static const String statusPending = 'Pending';

  /// Status chip for a place shown on Home.
  static const String statusApproved = 'Approved';

  /// Status chip for a place hidden from Home.
  static const String statusRejected = 'Rejected';

  /// Label of the place name field.
  static const String placeName = 'Name';

  /// Label of the area field.
  static const String area = 'Area';

  /// Fills the latitude and longitude fields from the device GPS.
  static const String useMyLocation = 'Use my location';

  /// Label of the latitude field.
  static const String latitude = 'Latitude';

  /// Label of the longitude field.
  static const String longitude = 'Longitude';

  /// Heading above the place description.
  static const String description = 'Description';

  /// Heading above the directions.
  static const String howToGetThere = 'How to get there';

  /// Heading above the optional notes.
  static const String extraInfo = 'Extra info';

  /// Sentence under the place naming the person who added it.
  static String addedBy(String name) => 'Added by $name';

  /// Shown when the maps link cannot be opened.
  static const String mapsOpenFailed = 'Maps could not be opened.';

  /// Opens a sample place detail page until the real list exists.
  static const String openPlace = 'Open a place';

  /// Title of the admin screen.
  static const String adminPanel = 'Admin';

  /// Label of the save button.
  static const String save = 'Save';

  /// Shown after a new place is saved. It is not on Home until it is approved.
  static const String placeSubmitted = 'The place was submitted for review.';

  /// Shown after an edit is saved. The place goes back to pending.
  static const String placeUpdated =
      'The place was updated and will be reviewed again.';

  /// Shown when a person opens the edit screen for someone else's place.
  static const String editNotAuthor = 'You can only edit your own places.';

  /// Opens the camera for one place photo.
  static const String camera = 'Camera';

  /// Opens the gallery so several place photos can be chosen.
  static const String gallery = 'Gallery';

  /// Shown when the camera cannot be opened.
  static const String cameraUnavailable = 'The camera could not be opened.';

  /// Shown when the gallery cannot be opened.
  static const String galleryUnavailable = 'The gallery could not be opened.';

  /// Shown when a picked file has no bytes or cannot be read.
  static const String photoUnreadable = 'A photo could not be read.';

  /// Shown when a gallery selection is larger than the photos still allowed.
  static const String tooManyPhotos =
      'Only 5 photos can be added. Extra photos were left out.';

  /// Tooltip on the button that removes one selected photo.
  static const String removePhoto = 'Remove photo';

  /// Shown when an upload fails for a reason the upload service did not name.
  static const String photosUploadFailed = 'The photos could not be uploaded.';

  /// Label of the approve button.
  static const String approve = 'Approve';

  /// Title of the approve confirmation.
  static const String approvePlaceTitle = 'Approve this place?';

  /// Explains that an approved place shows on Home.
  static const String approvePlaceMessage = 'It will appear on Home.';

  /// Shown after a place is approved.
  static const String placeApproved = 'The place was approved.';

  /// Label of the reject button.
  static const String reject = 'Reject';

  /// Title of the reject confirmation.
  static const String rejectPlaceTitle = 'Reject this place?';

  /// Explains that a rejected place stays off Home.
  static const String rejectPlaceMessage = 'It will not appear on Home.';

  /// Shown after a place is rejected.
  static const String placeRejected = 'The place was rejected.';

  /// Label of the delete button.
  static const String delete = 'Delete';

  /// Title of the delete confirmation.
  static const String deletePlaceTitle = 'Delete this place?';

  /// Explains that delete cannot be undone.
  static const String deletePlaceMessage = 'This cannot be undone.';

  /// Shown after a place is deleted.
  static const String placeDeleted = 'The place was deleted.';

  /// Label of the button that opens this place in Google Maps.
  static const String openInMaps = 'Open in maps';

  /// Title when a path does not match a screen.
  static const String pageNotFound = 'That page does not exist.';

  /// Body of that page. The back arrow returns to home.
  static const String pageNotFoundMessage =
      'This address is not a screen in the app.';

  /// Names the photo that failed. [number] is 1-based and [total] is the batch size.
  ///
  /// The sentence says the place was not saved, because the caller must stop
  /// after this instead of storing a place that is missing a photo.
  static String imageUploadFailed({
    required int number,
    required int total,
    required String reason,
  }) {
    return 'Image $number of $total could not be uploaded: $reason. The place was not saved.';
  }
}
