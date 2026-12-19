import 'package:hidden_places_travel_app/app/app_strings.dart';

/// Matches a simple email: characters, an @, characters, a dot, characters.
///
/// Spaces and a second @ fail the check. The pattern catches typos before
/// the value is sent to Firebase.
final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Matches a single digit. A password must contain at least one.
final RegExp _digitPattern = RegExp(r'[0-9]');

/// Checks that [value] is not null or only spaces.
///
/// Returns `null` when the value is valid. [TextFormField] treats `null` as
/// "no error" and shows the returned [String] under the field when it is not.
String? validateRequired(String? value) {
  // trim removes spaces so a field of only spaces counts as empty.
  if (value == null || value.trim().isEmpty) {
    return AppStrings.requiredField;
  }
  return null;
}

/// Checks that [value] is present and looks like an email address.
String? validateEmail(String? value) {
  // An empty field reports the required-field message, not the email message.
  final String? requiredError = validateRequired(value);
  if (requiredError != null) {
    return requiredError;
  }
  if (!_emailPattern.hasMatch(value!.trim())) {
    return AppStrings.invalidEmail;
  }
  return null;
}

/// Checks that [value] has at least 8 characters and one digit.
///
/// Spaces are kept. A space counts toward the length, and the password is
/// compared exactly when the user confirms it.
String? validatePassword(String? value) {
  if (value == null || value.isEmpty) {
    return AppStrings.requiredField;
  }
  if (value.length < 8) {
    return AppStrings.passwordTooShort;
  }
  if (!_digitPattern.hasMatch(value)) {
    return AppStrings.passwordNeedsDigit;
  }
  return null;
}

/// Checks that [value] is the same as [originalPassword].
String? validatePasswordConfirmation(String? value, String originalPassword) {
  if (value == null || value.isEmpty) {
    return AppStrings.requiredField;
  }
  if (value != originalPassword) {
    return AppStrings.passwordMismatch;
  }
  return null;
}

/// Turns typed number text into a [double].
///
/// A comma is replaced with a dot first. A phone set to Estonian can type
/// `59,437`, and [double.tryParse] only accepts a dot. Returns null when the
/// text is not a number. Any form that reads a coordinate must call this
/// instead of calling [double.tryParse] on the field text.
double? parseDecimal(String value) {
  return double.tryParse(value.trim().replaceAll(',', '.'));
}

/// Checks that [value] is a latitude from -90 to 90, including the ends.
String? validateLatitude(String? value) {
  return _validateCoordinate(
    value,
    minimum: -90,
    maximum: 90,
    rangeMessage: AppStrings.invalidLatitude,
  );
}

/// Checks that [value] is a longitude from -180 to 180, including the ends.
String? validateLongitude(String? value) {
  return _validateCoordinate(
    value,
    minimum: -180,
    maximum: 180,
    rangeMessage: AppStrings.invalidLongitude,
  );
}

/// Parses [value] as a number and checks that it lies inside the range.
///
/// [minimum] and [maximum] are included. "abc" and an empty field both fail.
/// The comma conversion lives in [parseDecimal].
String? _validateCoordinate(
  String? value, {
  required double minimum,
  required double maximum,
  required String rangeMessage,
}) {
  if (value == null || value.trim().isEmpty) {
    return AppStrings.requiredField;
  }
  final double? number = parseDecimal(value);
  if (number == null || number < minimum || number > maximum) {
    return rangeMessage;
  }
  return null;
}
