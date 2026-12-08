import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

import '../../../core/theme/app_colors.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/widgets/dialogs.dart';
import '../../auth/application/auth_messages.dart';
import '../../auth/application/validators.dart';
import '../../auth/presentation/widgets/auth_layout.dart';
import '../../notifications/application/notifications_providers.dart';
import '../../notifications/application/push_service.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/data/subscription_repository.dart'
    show SubscriptionException;
import '../../subscription/domain/subscription.dart';
import '../../team/presentation/team_view.dart' show subscriptionErrorText;
import '../application/user_profile.dart';
import 'name_fields.dart';

/// Profil: név, email-cím (megerősítéssel) és jelszó módosítása.
///
/// A beállítások egyik oldala (Scaffold nélkül).
class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final theme = Theme.of(context);
    if (user == null) return const SizedBox.shrink();
    final auth = ref.read(authServiceProvider);
    final l10n = context.l10n;
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final lang = Localizations.localeOf(context).languageCode;
    final fullName = profile.isEmpty
        ? (user.displayName ?? '')
        : profile.fullName(lang);
    final initials = fullName.trim().isNotEmpty
        ? fullName.trim()[0].toUpperCase()
        : (user.email ?? '?')[0].toUpperCase();

    return ListView(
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
                      child: Text(
                        initials,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(fullName, style: theme.textTheme.titleLarge),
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
                  _UnverifiedBanner(
                    auth: auth,
                    onResend: () => _run(
                      context,
                      () => auth.resendEmailVerification(),
                      l10n.profileVerificationSent,
                    ),
                  ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.badge_outlined),
                        title: Text(l10n.profileChangeName),
                        subtitle: Text(fullName.isEmpty ? '–' : fullName),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _changeName(context, ref, user, profile),
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.alternate_email),
                        title: Text(l10n.profileChangeEmail),
                        subtitle: Text(user.email ?? '–'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _changeEmail(context, auth),
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.password),
                        title: Text(l10n.profileChangePassword),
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
                      l10n.profileSignOut,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    onTap: () async {
                      final ok = await showConfirmDialog(
                        context,
                        title: l10n.profileSignOut,
                        message: l10n.profileSignOutConfirm,
                        confirmLabel: l10n.profileSignOut,
                      );
                      if (ok) {
                        // Ez az eszköz ne kapjon több értesítést.
                        await PushService.instance.stop(
                          ref.read(notificationsRepositoryProvider),
                        );
                        await auth.signOut();
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    key: const Key('profileDeleteAccount'),
                    leading: Icon(
                      Icons.person_remove_outlined,
                      color: theme.colorScheme.error,
                    ),
                    title: Text(
                      l10n.accountDelete,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    onTap: () => _deleteAccount(context, ref),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// A fiók végleges törlése. Élő előfizetést a felhasználónak magának
  /// kell előbb lemondania (a szerver is ellenőrzi).
  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final sub = ref.read(subscriptionProvider).value ?? Subscription.none;
    if (sub.paddleActive && !sub.cancelAtPeriodEnd) {
      await showMessageDialog(
        context,
        title: l10n.accountDelete,
        message: l10n.accountDeleteCancelFirst,
      );
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: l10n.accountDelete,
      message: l10n.accountDeleteConfirm,
      confirmLabel: l10n.accountDeleteButton,
    );
    if (!ok || !context.mounted) return;
    try {
      await PushService.instance.stop(
        ref.read(notificationsRepositoryProvider),
      );
      await ref.read(subscriptionRepositoryProvider).deleteAccount();
      await ref.read(authServiceProvider).signOut();
    } on SubscriptionException catch (e) {
      if (context.mounted) {
        await showMessageDialog(
          context,
          title: l10n.accountDelete,
          message: subscriptionErrorText(l10n, e.error),
        );
      }
    } catch (_) {
      if (context.mounted) showSnack(context, l10n.shareErrorGeneric);
    }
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
      if (context.mounted) {
        showSnack(context, authErrorMessage(e, context.l10n));
      }
    }
  }

  Future<void> _changeName(
    BuildContext context,
    WidgetRef ref,
    AuthUser user,
    UserProfile profile,
  ) async {
    // Régi fióknál a teljes névből javasolunk kezdőértéket.
    final lang = Localizations.localeOf(context).languageCode;
    final initial = profile.isEmpty
        ? _split(user.displayName ?? '', lang)
        : profile;
    final updated = await showNameDialog(context, initial: initial);
    if (updated == null || !context.mounted) return;
    await _run(
      context,
      () => ref.read(userProfileRepositoryProvider).save(updated),
      context.l10n.profileNameUpdated,
    );
  }

  static UserProfile _split(String name, String lang) {
    final parts = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (parts.isEmpty) return const UserProfile();
    if (parts.length == 1) return UserProfile(firstName: parts.single);
    return lang == 'hu'
        ? UserProfile(lastName: parts.first, firstName: parts.skip(1).join(' '))
        : UserProfile(
            firstName: parts.first,
            lastName: parts.skip(1).join(' '),
          );
  }

  Future<void> _changeEmail(BuildContext context, AuthService auth) {
    final l10n = context.l10n;
    return showAdaptiveForm<void>(
      context,
      builder: (_) => _CredentialDialog(
        title: l10n.profileChangeEmail,
        description: l10n.profileChangeEmailDescription,
        fields: [
          _FieldSpec(l10n.profileNewEmail, Validators(l10n).email, email: true),
        ],
        submitLabel: l10n.profileSendVerification,
        successMessage: l10n.profileEmailChangeSent,
        onSubmit: (password, values) => auth.requestEmailChange(
          currentPassword: password,
          newEmail: values[0],
        ),
      ),
    );
  }

  Future<void> _changePassword(BuildContext context, AuthService auth) {
    final l10n = context.l10n;
    return showAdaptiveForm<void>(
      context,
      builder: (_) => _CredentialDialog(
        title: l10n.profileChangePassword,
        fields: [
          _FieldSpec(
            l10n.profileNewPassword,
            Validators(l10n).password,
            secret: true,
          ),
          _FieldSpec(
            l10n.profileNewPasswordAgain,
            null,
            secret: true,
            mustMatchPrevious: true,
          ),
        ],
        submitLabel: l10n.profileChangePassword,
        successMessage: l10n.profilePasswordChanged,
        onSubmit: (password, values) => auth.updatePassword(
          currentPassword: password,
          newPassword: values[0],
        ),
      ),
    );
  }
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
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 10),
          persist: false,
          content: Text(widget.successMessage),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e, context.l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveForm(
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
                  label: context.l10n.profileCurrentPassword,
                  validator: (v) => (v == null || v.isEmpty)
                      ? context.l10n.valCurrentPassword
                      : null,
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
          child: Text(context.l10n.commonCancel),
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
        return v != _controllers[i - 1].text
            ? context.l10n.valValuesMismatch
            : null;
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

/// Figyelmeztetés a meg nem erősített email-címről.
///
/// A Firebase nem értesíti az appot, ha a felhasználó egy másik eszközön
/// vagy böngészőben rákattint a megerősítő linkre, ezért amíg ez a sáv
/// látszik, időnként (és az appba visszatéréskor) frissítjük a felhasználót.
/// A megerősítés után a sáv magától eltűnik.
class _UnverifiedBanner extends StatefulWidget {
  const _UnverifiedBanner({required this.auth, required this.onResend});

  final AuthService auth;
  final VoidCallback onResend;

  @override
  State<_UnverifiedBanner> createState() => _UnverifiedBannerState();
}

class _UnverifiedBannerState extends State<_UnverifiedBanner>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      await widget.auth.reloadUser();
    } catch (_) {
      // Hálózati hiba esetén a következő próbálkozás újra megpróbálja.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // A háttér olyan, mint a kiválasztott menüpont (primary). A gomb
    // világos témában narancs, sötétben a brand kék (a primary háttéren
    // is látszik).
    final fg = scheme.onPrimary;
    final buttonBg = dark ? AppColors.brand : AppColors.accent;
    return Card(
      key: const Key('unverifiedBanner'),
      color: scheme.primary,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: fg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.mark_email_unread_outlined, color: fg),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.profileEmailNotVerified,
                      style: theme.textTheme.titleSmall?.copyWith(color: fg),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 36, top: 4),
                child: Text(l10n.profileEmailNotVerifiedHint),
              ),
              const SizedBox(height: 12),
              // Egy sorban, egyforma magasan.
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: TextButton(
                        key: const Key('verifyResend'),
                        style: TextButton.styleFrom(
                          foregroundColor: fg,
                          minimumSize: const Size(64, AppTheme.buttonHeight),
                        ),
                        onPressed: widget.onResend,
                        child: Text(l10n.profileResend),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FilledButton(
                        key: const Key('verifyCheck'),
                        style: FilledButton.styleFrom(
                          backgroundColor: buttonBg,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _refresh,
                        child: Text(l10n.profileEmailVerifiedCheck),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
