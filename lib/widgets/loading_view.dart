import 'package:material_ui/material_ui.dart';

/// Centered spinner shown while a screen waits for data.
///
/// A [CircularProgressIndicator] keeps moving so the user can tell the app is
/// working and has not frozen. Its color comes from the theme.
///
/// The parent must have a height, such as a [Scaffold] body or an [Expanded].
/// [Center] cannot position itself inside an unbounded list.
class LoadingView extends StatelessWidget {
  /// Creates a loading indicator with no message.
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}
