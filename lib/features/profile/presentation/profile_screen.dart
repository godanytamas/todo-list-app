import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/widgets/dialogs.dart';
import '../../auth/application/auth_messages.dart';
import '../../auth/application/validators.dart';
import '../../auth/presentation/widgets/auth_layout.dart';

/// Profil: név, email-cím (megerősítéssel) és jelszó módosítása.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final theme = Theme.of(context);
    if (user == null) return const SizedBox.shrink();
    final auth = ref.read(authServiceProvider);
    final initials = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()[0].toUpperCase()
        : (user.email ?? '?')[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        child: Text(initials, style: theme.textTheme.headlineSmall),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.displayName ?? '',
                              style: theme.textTheme.titleLarge,
                            ),
                            Text(
                              user.email ?? '',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (!user.emailVerified)
                    Card(
                      color: theme.colorScheme.tertiaryContainer,
                      child: ListTile(
                        leading: const Icon(Icons.mark_email_unread_outlined),
                        title: const Text('Az email-címed nincs megerősítve'),
                        subtitle: const Text(
                          'Nézd meg a postafiókodat, vagy kérj új megerősítő levelet.',
                        ),
                        trailing: TextButton(
                          onPressed: () => _run(
                            context,
                            () => auth.resendEmailVerification(),
                            'Megerősítő levél elküldve.',
                          ),
                          child: const Text('Újraküldés'),
                        ),
                        onTap: () => auth.reloadUser(),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.badge_outlined),
                          title: const Text('Név módosítása'),
                          subtitle: Text(user.displayName ?? '–'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _changeName(context, auth, user),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        ListTile(
                          leading: const Icon(Icons.alternate_email),
                          title: const Text('Email-cím módosítása'),
                          subtitle: Text(user.email ?? '–'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _changeEmail(context, auth),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        ListTile(
                          leading: const Icon(Icons.password),
                          title: const Text('Jelszó módosítása'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _changePassword(context, auth),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.logout, color: theme.colorScheme.error),
                      title: Text(
                        'Kijelentkezés',
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      onTap: () async {
                        final ok = await showConfirmDialog(
                          context,
                          title: 'Kijelentkezés',
                          message: 'Biztosan kijelentkezel?',
                          confirmLabel: 'Kijelentkezés',
                        );
                        if (ok) await auth.signOut();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String success,
  ) async {
    try {
      await action();
      if (context.mounted) showSnack(context, success);
    } catch (e) {
      if (context.mounted) showSnack(context, authErrorMessage(e));
    }
  }

  Future<void> _changeName(
    BuildContext context,
    AuthService auth,
    AuthUser user,
  ) async {
    final name = await showTextInputDialog(
      context,
      title: 'Név módosítása',
      initialValue: user.displayName ?? '',
      hint: 'Teljes név',
    );
    if (name == null || !context.mounted) return;
    await _run(context, () => auth.updateDisplayName(name), 'Név frissítve.');
  }

  Future<void> _changeEmail(BuildContext context, AuthService auth) =>
      showDialog<void>(
        context: context,
        builder: (_) => _CredentialDialog(
          title: 'Email-cím módosítása',
          description:
              'Az új címre megerősítő levelet küldünk. A cím csak a levélben '
              'található link jóváhagyása után változik meg.',
          fields: const [
            _FieldSpec('Új email-cím', Validators.email, email: true),
          ],
          submitLabel: 'Megerősítő levél küldése',
          successMessage:
              'Megerősítő levél elküldve az új címre. Jóváhagyás után jelentkezz be újra.',
          onSubmit: (password, values) => auth.requestEmailChange(
            currentPassword: password,
            newEmail: values[0],
          ),
        ),
      );

  Future<void> _changePassword(BuildContext context, AuthService auth) =>
      showDialog<void>(
        context: context,
        builder: (_) => _CredentialDialog(
          title: 'Jelszó módosítása',
          fields: const [
            _FieldSpec('Új jelszó', Validators.password, secret: true),
            _FieldSpec('Új jelszó még egyszer', null, secret: true, mustMatchPrevious: true),
          ],
          submitLabel: 'Jelszó módosítása',
          successMessage: 'Jelszó módosítva.',
          onSubmit: (password, values) => auth.updatePassword(
            currentPassword: password,
            newPassword: values[0],
          ),
        ),
      );
}

class _FieldSpec {
  const _FieldSpec(
    this.label,
    this.validator, {
    this.secret = false,
    this.email = false,
    this.mustMatchPrevious = false,
  });

  final String label;
  final FormFieldValidator<String>? validator;
  final bool secret;
  final bool email;
  final bool mustMatchPrevious;
}

/// Biztonsági művelet párbeszédablak: a jelenlegi jelszót is bekéri, mert a
/// Firebase friss hitelesítést vár el email- és jelszócseréhez.
class _CredentialDialog extends StatefulWidget {
  const _CredentialDialog({
    required this.title,
    this.description,
    required this.fields,
    required this.submitLabel,
    required this.successMessage,
    required this.onSubmit,
  });

  final String title;
  final String? description;
  final List<_FieldSpec> fields;
  final String submitLabel;
  final String successMessage;
  final Future<void> Function(String currentPassword, List<String> values)
      onSubmit;

  @override
  State<_CredentialDialog> createState() => _CredentialDialogState();
}

class _CredentialDialogState extends State<_CredentialDialog> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  late final _controllers = [
    for (final _ in widget.fields) TextEditingController(),
  ];
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    for (final c in _controllers) {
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
      await widget.onSubmit(
        _current.text,
        _controllers.map((c) => c.text.trim()).toList(),
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(widget.successMessage)));
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.description != null) ...[
                  Text(widget.description!),
                  const SizedBox(height: 16),
                ],
                ErrorText(_error),
                for (var i = 0; i < widget.fields.length; i++) ...[
                  _buildField(i),
                  const SizedBox(height: 12),
                ],
                PasswordField(
                  controller: _current,
                  label: 'Jelenlegi jelszó',
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Add meg a jelenlegi jelszavad.' : null,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Mégse'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }

  Widget _buildField(int i) {
    final spec = widget.fields[i];
    String? validate(String? v) {
      if (spec.mustMatchPrevious && i > 0) {
        return v != _controllers[i - 1].text ? 'A két érték nem egyezik.' : null;
      }
      return spec.validator?.call(v);
    }

    if (spec.secret) {
      return PasswordField(
        controller: _controllers[i],
        label: spec.label,
        validator: validate,
        autofillHints: const [AutofillHints.newPassword],
      );
    }
    return TextFormField(
      controller: _controllers[i],
      keyboardType: spec.email ? TextInputType.emailAddress : null,
      validator: validate,
      decoration: InputDecoration(
        labelText: spec.label,
        prefixIcon: Icon(spec.email ? Icons.mail_outline : Icons.edit_outlined),
      ),
    );
  }
}
