import 'package:material_ui/material_ui.dart';

/// The only colors used in the app.
///
/// Widgets read these constants, or the [ColorScheme] built from them in
/// `theme.dart`. A color written as a hex value inside a screen would be easy
/// to miss when the palette changes, so it is not allowed.
///
/// This class cannot be constructed or extended. It only holds constants.
abstract final class AppColors {
  /// Deep ocean blue. App bar, main buttons, the floating action button.
  static const Color primary = Color(0xFF1F5F73);

  /// Amber. Highlights and the "pending" status badge.
  static const Color accent = Color(0xFFC27C0E);

  /// Dark red. Delete buttons, errors and the "rejected" status badge.
  static const Color danger = Color(0xFF8B1E2D);

  /// Green. The "approved" status badge and success messages.
  static const Color success = Color(0xFF3A7D44);

  /// Cool light gray behind the screens.
  static const Color background = Color(0xFFF4F6F7);

  /// White. Cards, dialogs and form fields.
  static const Color card = Color(0xFFFFFFFF);

  /// Dark gray for the main text.
  static const Color text = Color(0xFF1F2937);

  /// Medium gray for hints, dates and other secondary text.
  static const Color mutedText = Color(0xFF6B7280);

  /// Light gray for borders, dividers and disabled outlines.
  static const Color border = Color(0xFFD1D5DB);

  /// White text and icons drawn on [primary] or [danger] buttons.
  static const Color onPrimary = Color(0xFFFFFFFF);
}
