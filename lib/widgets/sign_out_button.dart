import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';

/// Confirms, then signs out.
///
/// The screen does not navigate. [AuthProvider] notifies the router, and the
/// router sends a signed-out person to login.
class SignOutButton extends StatelessWidget {
  /// Creates the log-out button.
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context) {
    // watch rebuilds this button when isBusy changes, so the spinner appears.
    final bool busy = context.watch<AuthProvider>().isBusy;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.medium),
      child: ElevatedButton(
        onPressed: busy ? null : () => _confirmAndSignOut(context),
        child: busy
            ? const SizedBox(
                width: AppSpacing.medium,
                height: AppSpacing.medium,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text(AppStrings.logOut),
      ),
    );
  }
}

/// Asks, then ends the session. The router opens login.
Future<void> _confirmAndSignOut(BuildContext context) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: const Text(AppStrings.logOutTitle),
        content: const Text(AppStrings.logOutMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text(AppStrings.logOut),
          ),
        ],
      );
    },
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  await context.read<AuthProvider>().signOut();
  if (!context.mounted) {
    return;
  }
  final AuthProvider auth = context.read<AuthProvider>();
  if (auth.isSignedIn) {
    final String? message = auth.errorMessage;
    if (message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
    return;
  }
  // Signed out. The router redirect opens login.
}
