import 'package:material_ui/material_ui.dart';

/// Spacing, corner radius and the minimum touch target.
///
/// Screens use these constants instead of writing raw numbers in `padding`
/// or `fontSize`. The text sizes themselves live in the [TextTheme].
abstract final class AppSpacing {
  /// Tight gap, for example between an icon and its label.
  static const double extraSmall = 4;

  /// Small gap inside a compact row.
  static const double small = 8;

  /// Default gap between related items.
  static const double medium = 12;

  /// Padding inside a card, and the horizontal padding of a button.
  static const double large = 16;

  /// Space between sections.
  static const double extraLarge = 24;

  /// Corner radius shared by cards, buttons and text fields.
  static const double radius = 12;

  /// Smallest tappable control. Material asks for at least 48 by 48.
  static const double minTouchTarget = 48;

  /// Ready-made radius so widgets do not call `BorderRadius.circular`.
  static const BorderRadius borderRadius = BorderRadius.all(
    Radius.circular(radius),
  );

  /// Padding used inside every card.
  static const EdgeInsets cardPadding = EdgeInsets.all(large);
}
