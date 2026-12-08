import '../../settings/presentation/settings_heading.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/domain/project.dart';
import '../../projects/presentation/widgets/project_appearance.dart';
import '../../projects/presentation/widgets/project_archive.dart';
import '../../projects/presentation/widgets/project_breadcrumb.dart';
import '../../projects/presentation/widgets/project_editor_dialog.dart';
import '../../projects/presentation/widgets/project_states_editor.dart';
import '../../tasks/presentation/widgets/task_kind.dart';
import '../application/sharing_providers.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/presentation/pro_gate.dart';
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
    // Ugyanaz, mint a beállítások szakaszcímei.
    final heading = SettingsHeading.styleOf(context);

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
              // 1. A projekt neve, színe, ikonja.
              // A szerkesztés gomb egy szinten a címmel (mint az
              // állapotoknál).
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.projectSettingsGeneral, style: heading),
                  ),
                  if (owner)
                    TextButton.icon(
                      key: const Key('projectEdit'),
                      onPressed: () =>
                          unawaited(_editProject(context, ref, project)),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(l10n.commonEdit),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
                  leading: ProjectAvatar(
                    colorValue: project.colorValue,
                    iconKey: project.iconKey,
                    size: 40,
                  ),
                  title: Text(
                    project.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              // 2. A munkafolyamat állapotai.
              Row(
                children: [
                  Expanded(child: Text(l10n.projectStates, style: heading)),
                  TextButton.icon(
                    key: const Key('projectStates'),
                    onPressed: () =>
                        unawaited(editProjectStates(context, ref, project)),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(l10n.commonEdit),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final (i, st) in project.states.indexed) ...[
                        if (i > 0)
                          Icon(
                            Icons.chevron_right,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        Chip(label: Text(stateLabel(st, l10n))),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              // 3. Közreműködők.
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
              const SizedBox(height: 28),
              // 4. Veszélyes zóna: archiválás (tulajdonos) vagy kilépés.
              Text(
                l10n.projectDangerZone,
                key: const Key('projectDangerZone'),
                style: heading,
              ),
              const SizedBox(height: 8),
              if (!owner)
                _LeaveButton(project: project)
              else
                // Mint a profilban a kijelentkezés: kártya, piros felirat.
                _ActionCard(
                  key: const Key('projectArchiveToggle'),
                  icon: project.archived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  label: project.archived
                      ? l10n.projectUnarchive
                      : l10n.projectArchive,
                  danger: !project.archived,
                  onTap: () => unawaited(_toggleArchive(context, ref, project)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editProject(
    BuildContext context,
    WidgetRef ref,
    Project p,
  ) async {
    final draft = await showProjectEditor(context, initial: p);
    if (draft == null) return;
    unawaited(
      ref
          .read(projectsRepositoryProvider)
          .update(
            p.copyWith(
              name: draft.name,
              colorValue: draft.colorValue,
              iconKey: draft.iconKey,
            ),
          ),
    );
  }

  Future<void> _toggleArchive(
    BuildContext context,
    WidgetRef ref,
    Project p,
  ) async {
    final done = await setProjectArchived(
      context,
      ref,
      p,
      archived: !p.archived,
    );
    if (done && !p.archived && context.mounted) {
      context.go(AppRoutes.projects);
    }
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

/// Kilépés gomb: a kilépés alatt a gomb helyén töltésjelző látszik.
class _LeaveButton extends ConsumerStatefulWidget {
  const _LeaveButton({required this.project});

  final Project project;

  @override
  ConsumerState<_LeaveButton> createState() => _LeaveButtonState();
}

class _LeaveButtonState extends ConsumerState<_LeaveButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    // Veszélyes művelet: mint a profilban a kijelentkezés.
    return _ActionCard(
      key: const Key('projectLeave'),
      icon: Icons.logout,
      label: context.l10n.shareLeave,
      busy: _busy,
      onTap: () => unawaited(
        leaveProjectFlow(
          context,
          ref,
          widget.project,
          onBusy: (busy) {
            if (mounted) setState(() => _busy = busy);
          },
        ),
      ),
    );
  }
}

/// Egysoros, kártyába tett művelet (pl. archiválás, kilépés), ugyanolyan,
/// mint a profil oldalon a kijelentkezés.
class _ActionCard extends StatelessWidget {
  const _ActionCard({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = true,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = danger ? scheme.error : scheme.primary;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(label, style: TextStyle(color: color)),
        trailing: busy
            ? SizedBox.square(
                key: const Key('projectLeaveBusy'),
                dimension: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: color,
                ),
              )
            : null,
        onTap: busy ? null : onTap,
      ),
    );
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
    // Free csomagban nem lehet vendéget hívni (a szerver is ellenőrzi).
    // Csapatprojektnél a csapat csomagja, személyesnél a saját számít.
    if (ref.read(projectOwnerLimitsProvider(widget.projectId)).maxGuests == 0) {
      await showProRequired(context, l10n.proGuests);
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
      if (e.error == SharingError.proRequired && mounted) {
        await showProRequired(context, l10n.proGuests);
        return;
      }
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
        // A gomb pontosan olyan magas, mint a mező (a hiba a sor alatt).
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    enabledBorder: _error == null
                        ? null
                        : OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.controlRadius,
                            ),
                            borderSide: BorderSide(
                              color: theme.colorScheme.error,
                              width: 1.2,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                key: const Key('projectInviteSend'),
                onPressed: _busy ? null : () => unawaited(_send()),
                icon: _busy
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.primary,
                        ),
                      )
                    : const Icon(Icons.send_outlined, size: 18),
                label: Text(l10n.shareInvite),
              ),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(
              _error!,
              key: const Key('projectInviteError'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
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
              icon: const Icon(Icons.delete_outline),
              onPressed: () => unawaited(_remove(context, ref)),
            )
          : null,
    );
  }
}

class _InviteTile extends ConsumerStatefulWidget {
  const _InviteTile({required this.invite, required this.projectId});

  final ProjectInvite invite;
  final String projectId;

  @override
  ConsumerState<_InviteTile> createState() => _InviteTileState();
}

class _InviteTileState extends ConsumerState<_InviteTile> {
  /// Folyamatban lévő művelet (újraküldés / visszavonás): a menü helyén
  /// töltésjelző látszik.
  bool _busy = false;

  ProjectInvite get invite => widget.invite;
  String get projectId => widget.projectId;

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
    setState(() => _busy = true);
    try {
      await action();
      if (context.mounted) _snack(context, done);
    } on SharingException catch (e) {
      if (context.mounted) _snack(context, sharingErrorText(e, l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
      trailing: _busy
          ? SizedBox.square(
              key: Key('projectInviteBusy-${invite.id}'),
              dimension: 48,
              child: Center(
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            )
          : ActionsMenuButton(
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
