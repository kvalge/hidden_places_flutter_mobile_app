import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/routes.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';
import 'package:hidden_places_travel_app/utils/validators.dart';
import 'package:hidden_places_travel_app/widgets/screen_scaffold.dart';

/// Email and password sign-in.
///
/// A successful sign-in does not navigate. [AuthProvider] notifies the router,
/// and the router sends a signed-in person to home.
class LoginScreen extends StatefulWidget {
  /// Creates the login screen.
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

/// Holds the field controllers and submits the form.
///
/// A [State] object stays alive while this screen is shown, so the typed
/// text is not lost on each rebuild. [dispose] releases the controllers.
class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Checks the fields, then asks [AuthProvider] to sign in.
  Future<void> _submit() async {
    // A second tap or the keyboard's done key must not start another request.
    if (context.read<AuthProvider>().isBusy) {
      return;
    }
    // validate() shows each field's error under the field. It does not
    // send anything when a field is empty or the email or password is wrong.
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      return;
    }
    await context.read<AuthProvider>().signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    // mounted is false when this screen was removed while sign-in was
    // waiting, for example because the router already opened home.
    // context must not be used after that.
    if (!mounted) {
      return;
    }
    final AuthProvider auth = context.read<AuthProvider>();
    final String? message = auth.errorMessage;
    if (message == null) {
      return;
    }
    // Show the message once, then clear it so a later rebuild does not
    // show the same snackbar again.
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    auth.clearError();
  }

  @override
  Widget build(BuildContext context) {
    // watch rebuilds the button when isBusy changes, so it can show a spinner
    // and ignore a second tap.
    final bool busy = context.watch<AuthProvider>().isBusy;
    return ScreenScaffold(
      title: AppStrings.signIn,
      showBackButton: false,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const <String>[AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: AppStrings.email),
              validator: validateEmail,
            ),
            const SizedBox(height: AppSpacing.medium),
            TextFormField(
              controller: _passwordController,
              obscureText: true,
              autofillHints: const <String>[AutofillHints.password],
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: AppStrings.password),
              // Length and a digit are required only when creating an account.
              // Sign-in sends any non-empty password to Firebase.
              validator: validateRequired,
              onFieldSubmitted: (_) => _submit(),
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.medium),
              child: ElevatedButton(
                onPressed: busy ? null : _submit,
                child: busy
                    ? const SizedBox(
                        width: AppSpacing.medium,
                        height: AppSpacing.medium,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(AppStrings.signIn),
              ),
            ),
            ScreenButton(
              label: AppStrings.createAccount,
              onPressed: busy ? null : () => context.push(AppRoutes.register),
            ),
          ],
        ),
      ),
    );
  }
}
