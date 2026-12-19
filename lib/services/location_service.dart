import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'package:hidden_places_travel_app/app/app_strings.dart';

/// A location failure with a message that can be shown to the user.
class LocationFailure implements Exception {
  /// Creates a failure whose [message] is plain English.
  LocationFailure(this.message);

  /// Text for a [SnackBar]. Each failure case has its own message.
  final String message;

  @override
  String toString() => message;
}

/// A position read from the device, in decimal degrees.
///
/// The form does not need the geolocator [Position] type. It only needs these
/// two numbers.
class DeviceLocation {
  /// Creates a position from [latitude] and [longitude].
  const DeviceLocation({required this.latitude, required this.longitude});

  /// Degrees north of the equator. Negative values are south.
  final double latitude;

  /// Degrees east of Greenwich. Negative values are west.
  final double longitude;
}

/// Reads the device position for the "Use my location" button.
///
/// Screens do not call the GPS plugin. A provider calls this service and
/// shows [LocationFailure.message]. This class does not build widgets and
/// does not open the settings screen.
class LocationService {
  /// How long to wait for one position. After this, the read stops.
  static const Duration positionTimeout = Duration(seconds: 15);

  /// Returns the current position, or throws [LocationFailure].
  ///
  /// GPS off, a denied permission, a permanently denied permission, and a
  /// timeout each throw their own message. Any other plugin error is caught
  /// too, so a failure does not crash the app.
  Future<DeviceLocation> currentLocation() async {
    try {
      // Location services are the device GPS switch. Permission is separate:
      // the app can be allowed while GPS itself is off.
      final bool servicesOn = await Geolocator.isLocationServiceEnabled();
      if (!servicesOn) {
        throw LocationFailure(AppStrings.locationServicesOff);
      }

      final LocationPermission permission = await _permission();
      switch (permission) {
        case LocationPermission.whileInUse:
        case LocationPermission.always:
          break;
        case LocationPermission.denied:
          throw LocationFailure(AppStrings.locationPermissionDenied);
        case LocationPermission.deniedForever:
          throw LocationFailure(AppStrings.locationPermissionDeniedForever);
        case LocationPermission.unableToDetermine:
          throw LocationFailure(AppStrings.locationPermissionUnknown);
      }

      // LocationAccuracy.high asks Android for a precise fix. timeLimit makes
      // geolocator throw TimeoutException if no position arrives in time.
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: positionTimeout,
        ),
      );
      return DeviceLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on LocationFailure {
      rethrow;
    } on TimeoutException {
      throw LocationFailure(AppStrings.locationTimeout);
    } on LocationServiceDisabledException {
      throw LocationFailure(AppStrings.locationServicesOff);
    } on PermissionDeniedException {
      throw LocationFailure(AppStrings.locationPermissionDenied);
    } catch (_) {
      throw LocationFailure(AppStrings.locationFailed);
    }
  }

  /// Returns the permission after asking, when asking is still possible.
  ///
  /// On Android, [Geolocator.checkPermission] reports a permanent block as
  /// [LocationPermission.denied]. Only [Geolocator.requestPermission] returns
  /// [LocationPermission.deniedForever], and it does so without showing the
  /// dialog again. That is why a denied check is followed by a request.
  Future<LocationPermission> _permission() async {
    final LocationPermission current = await Geolocator.checkPermission();
    if (current == LocationPermission.denied) {
      return Geolocator.requestPermission();
    }
    return current;
  }
}
