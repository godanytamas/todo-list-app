import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../auth/presentation/widgets/auth_layout.dart';
import '../../notifications/application/notifications_providers.dart';
import '../../notifications/application/push_service.dart';
import '../application/sharing_providers.dart';
import '../domain/project_invite.dart';
import 'sharing_messages.dart';

/// A meghívó linkje: ki, melyik projektbe hívott meg. Bejelentkezve
/// elfogadható vagy elutasítható; kijelentkezve a bejelentkezésre vagy a
/// regisztrációra visz, utána ide tér vissza.
class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key, required this.inviteId});

  final String inviteId;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  bool _busy = false;
  String? _error;

  void _toAuth(String path, String email) {
    ref.read(pendingInviteProvider.notifier).set(widget.inviteId);
    context.go(Uri(path: path, queryParameters: {'email': email}).toString());
  }

  Future<void> _respond(bool accept) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final projectId = await ref
          .read(sharingRepositoryProvider)
          .respond(widget.inviteId, accept: accept);
      ref.read(pendingInviteProvider.notifier).set(null);
      if (!mounted) return;
      context.go(
        projectId == null ? AppRoutes.projects : AppRoutes.project(projectId),
      );
    } on SharingException catch (e) {
      if (mounted) setState(() => _error = sharingErrorText(e, context.l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _switchAccount() async {
    ref.read(pendingInviteProvider.notifier).set(widget.inviteId);
    await PushService.instance.stop(ref.read(notificationsRepositoryProvider));
    await ref.read(authServiceProvider).signOut();
  }

  void _close() {
    ref.read(pendingInviteProvider.notifier).set(null);
    context.go(AppRoutes.projects);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final info = ref.watch(inviteInfoProvider(widget.inviteId));
    final user = ref.watch(authStateProvider).value;
    final theme = Theme.of(context);

    Widget busyLabel(String text) => _busy
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: theme.colorScheme.primary,
            ),
          )
        : Text(text);

    final back = user == null
        ? TextButton(
            onPressed: () => context.go(AppRoutes.signIn),
            child: Text(l10n.authSignInButton),
          )
        : TextButton(
            key: const Key('inviteBackToApp'),
            onPressed: _close,
            child: Text(l10n.inviteBackToApp),
          );

    final List<Widget> children;
    final value = info.value;
    if (info.isLoading && value == null) {
      children = [const Center(child: CircularProgressIndicator())];
    } else if (value == null) {
      children = [
        Text(l10n.inviteNotFound, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        back,
      ];
    } else {
      final invite = value.invite;
      final myEmail = user?.email?.trim().toLowerCase();
      final message = Text(
        l10n.inviteMessage(
          invite.invitedByName.isEmpty
              ? l10n.inviteSomeone
              : invite.invitedByName,
          invite.projectName,
        ),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge,
      );
      final recipient = Text(
        l10n.inviteRecipient(invite.email),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
      if (invite.status != InviteStatus.pending) {
        final accepted = invite.status == InviteStatus.accepted;
        children = [
          message,
          const SizedBox(height: 16),
          Text(
            accepted ? l10n.inviteAlreadyAccepted : l10n.inviteNoLongerValid,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          if (accepted && user != null && myEmail == invite.email)
            FilledButton(
              onPressed: () {
                ref.read(pendingInviteProvider.notifier).set(null);
                context.go(AppRoutes.project(invite.projectId));
              },
              child: Text(l10n.inviteOpenProject),
            ),
          back,
        ];
      } else if (user == null) {
        final signIn = value.registered;
        children = [
          message,
          const SizedBox(height: 8),
          recipient,
          const SizedBox(height: 16),
          Text(
            signIn ? l10n.inviteSignInHint : l10n.inviteRegisterHint,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('inviteContinue'),
            onPressed: () => _toAuth(
              signIn ? AppRoutes.signIn : AppRoutes.register,
              invite.email,
            ),
            child: Text(
              signIn ? l10n.authSignInButton : l10n.authCreateAccount,
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _toAuth(
              signIn ? AppRoutes.register : AppRoutes.signIn,
              invite.email,
            ),
            child: Text(signIn ? l10n.authRegisterLink : l10n.authHaveAccount),
          ),
        ];
      } else if (myEmail != invite.email) {
        children = [
          message,
          const SizedBox(height: 16),
          ErrorText(l10n.inviteWrongAccount(invite.email, user.email ?? '')),
          OutlinedButton(
            key: const Key('inviteSwitchAccount'),
            onPressed: () => unawaited(_switchAccount()),
            child: Text(l10n.inviteSwitchAccount),
          ),
          const SizedBox(height: 8),
          back,
        ];
      } else {
        children = [
          message,
          const SizedBox(height: 16),
          ErrorText(_error),
          FilledButton(
            key: const Key('inviteAccept'),
            onPressed: _busy ? null : () => unawaited(_respond(true)),
            child: busyLabel(l10n.inviteAccept),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('inviteDecline'),
            onPressed: _busy ? null : () => unawaited(_respond(false)),
            child: Text(l10n.inviteDecline),
          ),
          const SizedBox(height: 8),
          back,
        ];
      }
    }

    return AuthLayout(title: l10n.inviteTitle, children: children);
  }
}
