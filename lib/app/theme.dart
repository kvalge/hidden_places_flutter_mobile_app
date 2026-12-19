import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';

/// Builds the single light theme used by the whole app.
///
/// [ThemeData] is Flutter's set of visual defaults. A [MaterialApp] passes it
/// down the tree, and widgets read it with `Theme.of(context)` instead of
/// choosing their own colors and text sizes.
///
/// The palette is fixed by the course, so the [ColorScheme] is written out
/// color by color. [ColorScheme.fromSeed] would invent nearby colors and
/// would not keep these exact values.
ThemeData buildAppTheme() {
  // ColorScheme is the set of roles (primary, error, surface) that Material
  // widgets look up. Mapping our palette onto those roles keeps buttons, the
  // app bar and error text consistent.
  const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.accent,
    onSecondary: AppColors.onPrimary,
    error: AppColors.danger,
    onError: AppColors.onPrimary,
    surface: AppColors.card,
    onSurface: AppColors.text,
  );

  // TextTheme names sizes by role (title, body, label). Screens pick a role
  // and never set a font size of their own.
  const textTheme = TextTheme(
    headlineMedium: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      color: AppColors.text,
      height: 1.3,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: AppColors.text,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.text,
    ),
    bodyLarge: TextStyle(fontSize: 16, color: AppColors.text, height: 1.4),
    bodyMedium: TextStyle(fontSize: 14, color: AppColors.text, height: 1.4),
    bodySmall: TextStyle(fontSize: 12, color: AppColors.mutedText, height: 1.4),
    labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  );

  // One shape and one minimum size, reused by every button kind.
  const buttonShape = RoundedRectangleBorder(
    borderRadius: AppSpacing.borderRadius,
  );
  const buttonMinimumSize = Size(
    AppSpacing.minTouchTarget,
    AppSpacing.minTouchTarget,
  );
  const buttonPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.large,
    vertical: AppSpacing.small,
  );

  final inputBorder = OutlineInputBorder(
    borderRadius: AppSpacing.borderRadius,
    borderSide: const BorderSide(color: AppColors.border),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: AppColors.background,
    dividerColor: AppColors.border,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: const CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadius,
        side: BorderSide(color: AppColors.border),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadius),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.mutedText,
        minimumSize: buttonMinimumSize,
        padding: buttonPadding,
        shape: buttonShape,
        elevation: 0,
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        disabledForegroundColor: AppColors.mutedText,
        minimumSize: buttonMinimumSize,
        padding: buttonPadding,
        shape: buttonShape,
        side: const BorderSide(color: AppColors.primary),
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        disabledForegroundColor: AppColors.mutedText,
        minimumSize: buttonMinimumSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: textTheme.labelLarge,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      elevation: 2,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: buttonMinimumSize,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.card,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.large,
        vertical: AppSpacing.medium,
      ),
      hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
      labelStyle: textTheme.bodyMedium,
      errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.danger),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.danger, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.text,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.onPrimary,
      ),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadius,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: AppSpacing.large,
    ),
  );
}
