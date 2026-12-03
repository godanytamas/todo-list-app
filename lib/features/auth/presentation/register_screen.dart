import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/l10n/l10n.dart';
import '../../profile/application/user_profile.dart';
import '../../profile/presentation/name_fields.dart';
import '../application/auth_messages.dart';
import '../application/validators.dart';
import 'widgets/auth_layout.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.initialEmail});

  /// Előre kitöltött e-mail cím (pl. meghívó linkjéről érkezve).
  final String? initialEmail;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  late final _email = TextEditingController(text: widget.initialEmail ?? '');
  final _password = TextEditingController();
  final _password2 = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_firstName, _lastName, _email, _password, _password2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final profile = UserProfile(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
      );
      final auth = ref.read(authServiceProvider);
      final user = await auth.register(
        email: _email.text,
        password: _password.text,
        displayName: profile.fullName('en'),
      );
      // A név külön mezőkben is elmentődik a profilba (minden eszközön).
      await UserProfileRepository(
        UserScopedStore(uid: user.uid),
        auth,
      ).save(profile);
      // Sikeres regisztráció után a felhasználó be van jelentkezve,
      // a megerősítő emailt a firebase_kit küldi ki.
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e, context.l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final v = Validators(l10n);
    return AuthLayout(
      title: l10n.authRegisterTitle,
      subtitle: l10n.authRegisterSubtitle,
      children: [
        ErrorText(_error),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NameFields(firstName: _firstName, lastName: _lastName),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: v.email,
                  decoration: InputDecoration(
                    labelText: l10n.authEmail,
                    prefixIcon: const Icon(Icons.mail_outline),
                  ),
                ),
                const SizedBox(height: 12),
                PasswordField(
                  controller: _password,
                  validator: v.password,
                  autofillHints: const [AutofillHints.newPassword],
                ),
                const SizedBox(height: 12),
                PasswordField(
                  controller: _password2,
                  label: l10n.authPasswordAgain,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (s) =>
                      s != _password.text ? l10n.valPasswordsMismatch : null,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.authCreateAccount),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l10n.authHaveAccount),
            TextButton(
              onPressed: () => context.go(AppRoutes.signIn),
              child: Text(l10n.authSignInButton),
            ),
          ],
        ),
      ],
    );
  }
}
