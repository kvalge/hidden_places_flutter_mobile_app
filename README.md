# Hidden Corners

Hidden Corners is an Android app for sharing off-the-beaten-path travel places. A person creates an account, adds a place with photos and a map location, and an admin approves it before it appears for everyone.  
Built with Cursor.

## Screens and features

- **Splash** waits until the app knows whether anyone is signed in.
- **Login** and **Register** use email and password.
- **Home** lists approved places, with search, a country filter, pull-to-refresh, and an offline banner.
- **Place detail** shows the full text, a photo carousel, and a link that opens the location in Google Maps.
- **Add place** and **Edit place** share one form. A new or edited place is saved as pending. Only the author can edit. The form accepts up to 5 photos and can fill the coordinates from the phone.
- **Profile** lists that person's places with a status word (Pending, Approved, or Rejected), and can edit, delete, or log out.
- **Admin** lists places waiting for review, oldest first, and can approve, reject, or delete one. Anyone who is not an admin is sent back to Home.

Course requirements covered here:

- Create, read, update, and delete places, with validation and a confirmation before delete or log out.
- Places start as pending. Only an approved place is on Home.
- Search by name or area, and filter by country.
- Status is shown as text, not only as a color.
- Loading, error, and empty states, and a snackbar after a save, an update, or a delete.
- Failed sign-ins (wrong password, duplicate email, no network) show a message in the app and never crash it.
- The app remembers the signed-in user across restarts, and log out is on the Profile screen.

Five advanced features:

1. **Firebase Authentication** for register, login, and log out.
2. **Camera and gallery** for up to 5 place photos.
3. **Real-time Firestore streams** for Home, Profile, and the admin list.
4. **sqflite offline cache** so Home can show the last saved approved places without a network.
5. **GPS** ("Use my location") to fill latitude and longitude.

## Tools

- Flutter 3.50.1
- Dart 3.14.0
- Android SDK 37
- NDK 28.2.13676358

Install that NDK version in Android Studio's SDK Manager (SDK Tools → NDK). The app will not build until it is installed. Also install "Android SDK Command-line Tools (latest)" in the same SDK Manager (SDK Tools tab), otherwise Flutter cannot find the Android toolchain.

## Build and run

Use Git Bash. `google-services.json` and the Cloudinary settings are already in the repo, so a grader needs no Firebase or Cloudinary account to run the app.

```bash
git clone https://gitlab.cs.taltech.ee/kvalge/icd0018-flutter-final.git
cd hidden_places_travel_app
flutter pub get
flutter emulators --launch <emulator-id>
flutter run
```

Run `flutter emulators` first if you need the emulator id. You can also start the emulator from Android Studio, then run `flutter run`.

## Test accounts

Sign-in details are in `login_credentials.yaml` in the project root. That file has one normal user and one admin. The values are not copied here.

## Set up your own backend

Skip this section if you are only running the app that is already in the repo.

### Firebase

1. Create a project in the [Firebase Console](https://console.firebase.google.com/).
2. Register an Android app with the package name `com.example.hidden_places_travel_app`.
3. Download `google-services.json` and put it in `android/app/`.
4. In Authentication, enable the Email/Password sign-in method.
5. Create a Cloud Firestore database.
6. Open Firestore → Rules, paste the contents of `firestore.rules` from the repo root, and publish. That replaces the open test-mode rules.

To make an admin, open that person's document in the `users` collection and change `role` to `admin`. The app never writes that role. Sign out and sign in again so the new role is loaded.

### Cloudinary

Place photos use an unsigned upload preset. Do not put the Cloudinary API secret in the app.

1. Create an account at [Cloudinary](https://cloudinary.com/).
2. Copy the cloud name into `cloudinaryCloudName` in `lib/app/config.dart`.
3. Under Settings → Upload → Upload presets, add a preset named `hidden_corners_unsigned`.
4. Set the signing mode to Unsigned.
5. Set the folder to `hidden_corners`.
6. Set allowed formats to `jpg,jpeg,png,webp`.
7. Add an incoming transformation of `c_limit,w_1600,h_1600`. An unsigned preset has no maximum-file-size field, so this resize is the size limit.

The preset name is also `cloudinaryUploadPreset` in `lib/app/config.dart`.

## Project structure

The UI never calls Firestore, Cloudinary, sqflite, or GPS itself. The flow is always Screen → Provider → Service.

- `lib/screens/` — one screen each: splash, login, register, home, place detail, add/edit, profile, admin.
- `lib/widgets/` — shared pieces such as loading, error, empty, cards, and the status badge.
- `lib/providers/` — app state (`AuthProvider`, `PlacesProvider`, `AdminProvider`).
- `lib/services/` — Firebase Auth, Firestore, Cloudinary, sqflite, and GPS.
- `lib/models/` — the user and place data classes.
- `lib/utils/` — form checks, including email, password, and coordinates.
- `lib/app/` — colors, spacing, text, theme, routes, and the Cloudinary settings.

## Checks

From the project folder in Git Bash:

```bash
flutter analyze
dart format lib test
flutter test
```

`flutter analyze` should report no issues. `flutter test` runs the three tests in `test/app_unit_test.dart` (email validator, password validator, and a place save-and-read round trip).

## Known limitations

- Photos stay on Cloudinary after a place is deleted or a photo is removed. An unsigned preset cannot delete files.
- The admin role is set by hand in the Firebase console.
- Creating, editing, and deleting places are disabled while offline.
- The app is built for Android only.
