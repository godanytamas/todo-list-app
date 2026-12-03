import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/domain/project.dart';
import '../../projects/presentation/widgets/project_breadcrumb.dart';
import '../application/sharing_providers.dart';
import '../domain/project_invite.dart';
import 'project_sharing_actions.dart';
import 'sharing_messages.dart';

/// A projekt beállításai: közreműködők, meghívás e-mail címmel, függő
/// meghívók. A tulajdonos hívhat meg és távolíthat el tagot; a többiek
/// itt léphetnek ki a projektből.
class ProjectSettingsScreen extends ConsumerWidget {
  const ProjectSettingsScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(projectProvider(projectId));
    final uid = ref.watch(currentUidProvider);
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (project == null) {
      return Scaffold(
        appBar: AppBar(
          leading: shellMenuButton(context),
          actions: appBarActions(),
        ),
        body: ref.watch(projectsProvider).isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off, title: l10n.projectNotFound),
      );
    }

    final owner = project.isOwner(uid);
    final invites = owner
        ? ref.watch(projectInvitesProvider(projectId)).value ?? const []
        : const <ProjectInvite>[];
    final heading = theme.textTheme.titleLarge?.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w500,
    );

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: ProjectBreadcrumb(
          project: project,
          subtitle: l10n.projectSettings,
          onBack: () => context.go(AppRoutes.project(projectId)),
        ),
        actions: appBarActions(),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            key: const Key('projectSettings'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
            children: [
              Text(l10n.shareCollaborators, style: heading),
              const SizedBox(height: 4),
              Text(
                owner ? l10n.shareOwnerHint : l10n.shareMemberHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              if (owner) ...[
                _InviteForm(projectId: projectId),
                const SizedBox(height: 16),
              ],
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final m in _members(project, uid))
                      _MemberTile(
                        project: project,
                        member: m,
                        isMe: m.uid == uid,
                        canRemove: owner && m.uid != project.ownerId,
                      ),
                    for (final i in invites)
                      _InviteTile(invite: i, projectId: projectId),
                  ],
                ),
              ),
              if (!owner) ...[
                const SizedBox(height: 24),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    key: const Key('projectLeave'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    icon: const Icon(Icons.logout),
                    label: Text(l10n.shareLeave),
                    onPressed: () =>
                        unawaited(leaveProjectFlow(context, ref, project)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// A tagok: elöl a tulajdonos, utána név szerint.
  static List<ProjectMember> _members(Project p, String? uid) {
    final list = [
      for (final id in p.members) p.memberInfo[id] ?? ProjectMember(uid: id),
    ];
    list.sort((a, b) {
      if (a.uid == p.ownerId) return -1;
      if (b.uid == p.ownerId) return 1;
      return a.label.toLowerCase().compareTo(b.label.toLowerCase());
    });
    return list;
  }
}

class _InviteForm extends ConsumerStatefulWidget {
  const _InviteForm({required this.projectId});

  final String projectId;

  @override
  ConsumerState<_InviteForm> createState() => _InviteFormState();
}

class _InviteFormState extends ConsumerState<_InviteForm> {
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _sent;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = context.l10n;
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() {
        _error = l10n.valEmailInvalid;
        _sent = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _sent = null;
    });
    try {
      final mailed = await ref
          .read(sharingRepositoryProvider)
          .invite(widget.projectId, email);
      if (!mounted) return;
      _email.clear();
      setState(
        () => _sent = mailed
            ? l10n.shareInviteSent(email)
            : l10n.shareInviteSentNoMail(email),
      );
    } on SharingException catch (e) {
      if (mounted) setState(() => _error = sharingErrorText(e, l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                key: const Key('projectInviteEmail'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => unawaited(_send()),
                decoration: InputDecoration(
                  hintText: l10n.shareInviteHint,
                  prefixIcon: const Icon(Icons.mail_outline),
                  errorText: _error,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                key: const Key('projectInviteSend'),
                onPressed: _busy ? null : () => unawaited(_send()),
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined, size: 18),
                label: Text(l10n.shareInvite),
              ),
            ),
          ],
        ),
        if (_sent != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _sent!,
              key: const Key('projectInviteSent'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
      ],
    );
  }
}

class _MemberTile extends ConsumerWidget {
  const _MemberTile({
    required this.project,
    required this.member,
    required this.isMe,
    required this.canRemove,
  });

  final Project project;
  final ProjectMember member;
  final bool isMe;
  final bool canRemove;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final name = member.label.isEmpty ? l10n.shareUnknownMember : member.label;
    final ok = await showConfirmDialog(
      context,
      title: l10n.shareRemoveTitle,
      message: l10n.shareRemoveMessage(name, project.name),
      confirmLabel: l10n.shareRemove,
    );
    if (!ok) return;
    try {
      await ref
          .read(sharingRepositoryProvider)
          .removeMember(project.id, member.uid);
    } on SharingException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(persist: false, content: Text(sharingErrorText(e, l10n))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final label = member.label.isEmpty
        ? (isMe ? l10n.shareYou : l10n.shareUnknownMember)
        : (isMe ? '${member.label} (${l10n.shareYou})' : member.label);
    final isOwner = member.uid == project.ownerId;
    return ListTile(
      key: Key('projectMember-${member.uid}'),
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.primaryContainer,
        foregroundColor: theme.colorScheme.onPrimaryContainer,
        child: Text(
          (member.label.isEmpty ? '?' : member.label.characters.first)
              .toUpperCase(),
        ),
      ),
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: member.email.isEmpty || member.email == member.label
          ? null
          : Text(member.email, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: isOwner
          ? Chip(label: Text(l10n.shareOwner))
          : canRemove
          ? IconButton(
              key: Key('projectMemberRemove-${member.uid}'),
              tooltip: l10n.shareRemove,
              icon: const Icon(Icons.person_remove_outlined),
              onPressed: () => unawaited(_remove(context, ref)),
            )
          : null,
    );
  }
}

class _InviteTile extends ConsumerWidget {
  const _InviteTile({required this.invite, required this.projectId});

  final ProjectInvite invite;
  final String projectId;

  void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(persist: false, content: Text(text)));

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String done,
  ) async {
    final l10n = context.l10n;
    try {
      await action();
      if (context.mounted) _snack(context, done);
    } on SharingException catch (e) {
      if (context.mounted) _snack(context, sharingErrorText(e, l10n));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final repo = ref.read(sharingRepositoryProvider);
    return ListTile(
      key: Key('projectInvite-${invite.id}'),
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        foregroundColor: theme.colorScheme.onSurfaceVariant,
        child: const Icon(Icons.schedule_send_outlined, size: 20),
      ),
      title: Text(invite.email, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(l10n.shareInvitePending),
      trailing: ActionsMenuButton(
        key: Key('projectInviteMenu-${invite.id}'),
        actions: [
          MenuAction(
            key: Key('projectInviteResend-${invite.id}'),
            icon: Icons.forward_to_inbox_outlined,
            label: l10n.shareInviteResend,
            onSelected: () => unawaited(
              _run(
                context,
                () => repo.invite(projectId, invite.email),
                l10n.shareInviteSent(invite.email),
              ),
            ),
          ),
          MenuAction(
            key: Key('projectInviteRevoke-${invite.id}'),
            icon: Icons.cancel_outlined,
            label: l10n.shareInviteRevoke,
            destructive: true,
            onSelected: () => unawaited(
              _run(
                context,
                () => repo.revoke(invite.id),
                l10n.shareInviteRevoked(invite.email),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
