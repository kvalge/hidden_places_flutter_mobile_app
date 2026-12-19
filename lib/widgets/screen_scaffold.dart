import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/routes.dart';

/// A screen with an app bar and a safe area.
///
/// [showBackButton] is false only on login and home, which have nowhere to
/// return to. Every other screen shows a back arrow.
///
/// [scroll] is true for a normal page, so a long form still fits in landscape.
/// A loading or error view needs the body's height, so those screens pass
/// false. [Center] cannot position itself inside an unbounded scroll view.
class ScreenScaffold extends StatelessWidget {
  /// Creates the shared screen frame.
  const ScreenScaffold({
    required this.title,
    required this.child,
    this.showBackButton = true,
    this.scroll = true,
    super.key,
  });

  /// Text in the app bar.
  final String title;

  /// The screen body. It is wrapped in a scroll view when [scroll] is true.
  final Widget child;

  /// When true, the app bar shows a back arrow.
  final bool showBackButton;

  /// When true, [child] scrolls and has the shared page padding.
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: false,
        leading: showBackButton ? const _BackButton() : null,
      ),
      body: SafeArea(
        child: scroll
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.large),
                child: child,
              )
            : child,
      ),
    );
  }
}

/// Back control used by every screen except login and home.
///
/// [context.pop] removes the screen that was opened with [context.push].
/// If this screen was opened directly, there is nothing to pop, so [context.go]
/// returns to home. That go call is top-level navigation, which is what go is
/// for.
class _BackButton extends StatelessWidget {
  /// Creates the back arrow.
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppStrings.back,
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.go(AppRoutes.home);
      },
    );
  }
}

/// Full-width button with the shared theme style.
class ScreenButton extends StatelessWidget {
  /// Creates a button. [onPressed] is null while the button must not be tapped.
  const ScreenButton({required this.label, required this.onPressed, super.key});

  /// Text on the button.
  final String label;

  /// What the button does, or null when it must not be tappable.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.medium),
      child: ElevatedButton(onPressed: onPressed, child: Text(label)),
    );
  }
}
