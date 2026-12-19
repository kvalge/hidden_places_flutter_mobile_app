import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';
import 'package:hidden_places_travel_app/utils/validators.dart';
import 'package:hidden_places_travel_app/widgets/screen_scaffold.dart';

/// New account form.
///
/// A successful registration does not navigate. [AuthProvider] notifies the
/// router, and the router sends a signed-in person to home. The back arrow
/// returns to login.
class RegisterScreen extends StatefulWidget {
  /// Creates the register screen.
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

/// Holds the field controllers and submits the form.
///
/// A [State] object stays alive while this screen is shown, so the typed
/// text is not lost on each rebuild. [dispose] releases the controllers.
class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  /// Checks the fields, then asks [AuthProvider] to create the account.
  Future<void> _submit() async {
    // A second tap or the keyboard's done key must not start another request.
    if (context.read<AuthProvider>().isBusy) {
      return;
    }
    // validate() shows each field's error under the field.
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      return;
    }
    await context.read<AuthProvider>().register(
      // trim removes spaces the person did not mean to include.
      email: _emailController.text.trim(),
      displayName: _nameController.text.trim(),
      password: _passwordController.text,
    );
    // mounted is false when this screen was removed while registration was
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
      title: AppStrings.registerTitle,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              controller: _nameController,
              autofillHints: const <String>[AutofillHints.name],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: AppStrings.displayName,
              ),
              validator: validateRequired,
            ),
            const SizedBox(height: AppSpacing.medium),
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
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: AppStrings.password),
              validator: validatePassword,
            ),
            const SizedBox(height: AppSpacing.medium),
            TextFormField(
              controller: _confirmController,
              obscureText: true,
              autofillHints: const <String>[AutofillHints.password],
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: AppStrings.confirmPassword,
              ),
              // Read the password controller here, when the form is checked,
              // so a change to the first password is included.
              validator: (String? value) {
                return validatePasswordConfirmation(
                  value,
                  _passwordController.text,
                );
              },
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
                    : const Text(AppStrings.createAccount),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
