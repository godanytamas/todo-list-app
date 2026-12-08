import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/adaptive_dropdown.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/rich_text_editor.dart' show openExternalLink;
import '../../settings/presentation/settings_heading.dart';
import '../../sharing/presentation/member_label.dart' show MemberAvatar;
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/domain/tier.dart';
import '../../subscription/presentation/pro_gate.dart';
import '../../tasks/domain/task_attachment.dart' show formatFileSize;
import '../application/team_providers.dart';
import '../domain/team.dart';

/// Beállítások → Csapat: csapat létrehozása, meghívók, tagok és
/// szerepkörök, a csapat előfizetése (csak a tulajdonos, weben/Windowson).
class TeamView extends ConsumerStatefulWidget {
  const TeamView({super.key});

  @override
  ConsumerState<TeamView> createState() => _TeamViewState();
}

class _TeamViewState extends ConsumerState<TeamView> {
  /// Folyamatban lévő művelet (gomb kulcsa), amíg tart, a gombok tiltva.
  String? _busy;

  Future<void> _run(
    String what,
    Future<void> Function() action, {
    String? done,
  }) async {
    final l10n = context.l10n;
    setState(() => _busy = what);
    try {
      await action();
      if (mounted && done != null) showSnack(context, done);
    } on TeamException catch (e) {
      if (mounted) showSnack(context, teamErrorText(l10n, e.error));
    } catch (_) {
      if (mounted) showSnack(context, l10n.shareErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _create() async {
    final l10n = context.l10n;
    final name = await showTextInputDialog(
      context,
      title: l10n.teamCreate,
      hint: l10n.teamName,
      confirmLabel: l10n.teamCreate,
    );
    if (name == null || !mounted) return;
    await _run('create', () => ref.read(teamRepositoryProvider).create(name));
  }

  Future<void> _rename(Team team) async {
    final l10n = context.l10n;
    final name = await showTextInputDialog(
      context,
      title: l10n.teamRename,
      initialValue: team.name,
      hint: l10n.teamName,
    );
    if (name == null || name == team.name || !mounted) return;
    await _run('rename', () => ref.read(teamRepositoryProvider).rename(name));
  }

  Future<void> _invite() async {
    final l10n = context.l10n;
    final email = await showTextInputDialog(
      context,
      title: l10n.teamInvite,
      hint: l10n.teamInviteEmailHint,
      confirmLabel: l10n.teamInvite,
    );
    if (email == null || !mounted) return;
    setState(() => _busy = 'invite');
    try {
      final mailed = await ref.read(teamRepositoryProvider).invite(email);
      if (mounted) {
        showSnack(context, mailed ? l10n.teamInviteSent : l10n.teamInviteSaved);
      }
    } on TeamException catch (e) {
      if (mounted) showSnack(context, teamErrorText(l10n, e.error));
    } catch (_) {
      if (mounted) showSnack(context, l10n.shareErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  /// Egy tag műveletei alsó lapon / párbeszédablakban.
  Future<void> _memberActions(Team team, TeamMember m, TeamRole myRole) async {
    final l10n = context.l10n;
    final me = ref.read(currentUidProvider);
    final canRole = myRole == TeamRole.owner && m.role != TeamRole.owner;
    final canRemove =
        m.uid != me &&
        m.role != TeamRole.owner &&
        (myRole == TeamRole.owner ||
            (myRole == TeamRole.admin && m.role == TeamRole.member));
    final action = await showAdaptiveSheet<String>(
      context,
      builder: (context) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: MemberAvatar(label: m.label),
              title: Text(m.label),
              subtitle: Text(m.email),
            ),
            const Divider(height: 1),
            if (canRole && m.role == TeamRole.member)
              ListTile(
                key: const Key('teamMakeAdmin'),
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: Text(l10n.teamMakeAdmin),
                onTap: () => Navigator.pop(context, 'admin'),
              ),
            if (canRole && m.role == TeamRole.admin)
              ListTile(
                key: const Key('teamMakeMember'),
                leading: const Icon(Icons.person_outline),
                title: Text(l10n.teamMakeMember),
                onTap: () => Navigator.pop(context, 'member'),
              ),
            if (canRemove)
              ListTile(
                key: const Key('teamRemoveMember'),
                leading: Icon(
                  Icons.person_remove_outlined,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(l10n.teamRemove),
                onTap: () => Navigator.pop(context, 'remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    final repo = ref.read(teamRepositoryProvider);
    switch (action) {
      case 'admin':
        await _run('role', () => repo.setRole(m.uid, TeamRole.admin));
      case 'member':
        await _run('role', () => repo.setRole(m.uid, TeamRole.member));
      case 'remove':
        final heirs = team.members
            .where((x) => x.uid != m.uid && x.role.canManage)
            .toList();
        final heir = await showAdaptiveForm<String>(
          context,
          builder: (_) => _RemoveMemberForm(
            member: m,
            heirs: heirs,
            initial: heirs.any((h) => h.uid == me) ? me! : team.ownerId,
          ),
        );
        if (heir == null || !mounted) return;
        await _run(
          'remove',
          () => repo.removeMember(m.uid, takeoverBy: heir),
          done: l10n.teamRemoved,
        );
    }
  }

  Future<void> _leave() async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.teamLeave,
      message: l10n.teamLeaveMessage,
      confirmLabel: l10n.teamLeave,
    );
    if (!ok || !mounted) return;
    await _run('leave', () => ref.read(teamRepositoryProvider).leave());
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.teamDelete,
      message: l10n.teamDeleteMessage,
      confirmLabel: l10n.teamDelete,
    );
    if (!ok || !mounted) return;
    await _run('delete', () => ref.read(teamRepositoryProvider).delete());
  }

  /// Csapat előfizetés vagy ügyfélportál (csak a tulajdonos).
  Future<void> _paddle(String what) async {
    final l10n = context.l10n;
    final repo = ref.read(subscriptionRepositoryProvider);
    setState(() => _busy = what);
    try {
      final url = what == 'portal'
          ? await repo.portalUrl(team: true)
          : await repo.checkoutUrl(what);
      await openExternalLink(url);
    } catch (_) {
      if (mounted) showSnack(context, l10n.subscriptionPaymentFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _busyIcon(String what, IconData icon) => _busy == what
      ? const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Icon(icon, size: 18);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final teamAsync = ref.watch(myTeamProvider);
    final team = teamAsync.value;
    final invites = ref.watch(myTeamInvitesProvider).value ?? const [];

    return ListView(
      key: const Key('teamView'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (invites.isNotEmpty && team == null) ...[
                  SettingsHeading(l10n.teamInvitesForMe),
                  for (final inv in invites) _myInviteCard(inv),
                ],
                if (team == null)
                  ..._noTeam(muted)
                else
                  ..._teamBody(team, muted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _myInviteCard(TeamInvite inv) {
    final l10n = context.l10n;
    final repo = ref.read(teamRepositoryProvider);
    return Card(
      key: Key('teamInvite-${inv.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(l10n.teamInviteFrom(inv.invitedByName, inv.teamName)),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _busy != null
                      ? null
                      : () => _run(
                          'decline',
                          () => repo.respond(inv.id, accept: false),
                        ),
                  child: Text(l10n.teamDecline),
                ),
                FilledButton(
                  key: Key('teamAccept-${inv.id}'),
                  onPressed: _busy != null
                      ? null
                      : () => _run(
                          'accept',
                          () => repo.respond(inv.id, accept: true),
                          done: l10n.teamJoined,
                        ),
                  child: Text(l10n.teamAccept),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _noTeam(TextStyle? muted) {
    final l10n = context.l10n;
    return [
      SettingsHeading(l10n.settingsTeam),
      Text(l10n.teamIntro, style: muted),
      const SizedBox(height: 16),
      FilledButton.icon(
        key: const Key('teamCreate'),
        onPressed: _busy != null ? null : _create,
        icon: _busyIcon('create', Icons.group_add_outlined),
        label: Text(l10n.teamCreate),
      ),
    ];
  }

  List<Widget> _teamBody(Team team, TextStyle? muted) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final me = ref.watch(currentUidProvider);
    final myRole = team.roleOf(me);
    final date = DateFormat.yMMMMd(l10n.localeName);
    final decimal = l10n.localeName.startsWith('hu') ? ',' : '.';
    final active = team.effective == Tier.team;
    final pending = myRole.canManage
        ? ref.watch(teamInvitesProvider).value ?? const <TeamInvite>[]
        : const <TeamInvite>[];
    final periodEnd = team.currentPeriodEnd;
    final until = team.tierUntil;
    final validity = !active
        ? l10n.teamNotActive
        : team.paddleActive && periodEnd != null && team.cancelAtPeriodEnd
        ? l10n.subscriptionCancelledUntil(date.format(periodEnd))
        : team.paddleActive && periodEnd != null
        ? l10n.subscriptionRenews(date.format(periodEnd))
        : until == null
        ? l10n.subscriptionNoExpiry
        : l10n.subscriptionValidUntil(date.format(until));

    return [
      SettingsHeading(l10n.settingsTeam),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: 12,
                children: [
                  Icon(
                    active ? Icons.groups : Icons.groups_outlined,
                    color: theme.colorScheme.primary,
                    size: 32,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          team.name,
                          key: const Key('teamName'),
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          '${roleLabel(l10n, myRole)} · $validity',
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                  if (myRole.canManage)
                    IconButton(
                      key: const Key('teamRename'),
                      tooltip: l10n.teamRename,
                      onPressed: _busy != null ? null : () => _rename(team),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Text(
                l10n.teamSeats(team.members.length, team.seats),
                key: const Key('teamSeats'),
              ),
              if (active) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: Text(l10n.subscriptionStorage)),
                    Text(
                      '${formatFileSize(team.storageBytes, decimal: decimal)}'
                      ' / ${formatFileSize(team.storageQuotaBytes, decimal: decimal)}',
                      style: muted,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: (team.storageBytes / team.storageQuotaBytes)
                      .clamp(0, 1)
                      .toDouble(),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
              ],
              const SizedBox(height: 8),
              Text(l10n.teamSeatsHint, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
      ..._billing(team, myRole, muted),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(child: SettingsHeading(l10n.teamMembers)),
          if (myRole.canManage)
            TextButton.icon(
              key: const Key('teamInviteButton'),
              onPressed: _busy != null ? null : _invite,
              icon: _busyIcon('invite', Icons.person_add_alt_outlined),
              label: Text(l10n.teamInvite),
            ),
        ],
      ),
      Card(
        child: Column(
          children: [
            for (final m in team.members)
              ListTile(
                key: Key('teamMember-${m.uid}'),
                leading: MemberAvatar(label: m.label),
                title: Text(m.uid == me ? l10n.commonYou : m.label),
                subtitle: m.email.isEmpty ? null : Text(m.email),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Text(roleLabel(l10n, m.role), style: muted),
                    if (myRole.canManage &&
                        m.uid != me &&
                        m.role != TeamRole.owner)
                      IconButton(
                        key: Key('teamMemberMenu-${m.uid}'),
                        onPressed: _busy != null
                            ? null
                            : () => _memberActions(team, m, myRole),
                        icon: const Icon(Icons.more_vert),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      if (pending.isNotEmpty) ...[
        SettingsHeading(l10n.teamPendingInvites),
        Card(
          child: Column(
            children: [
              for (final inv in pending)
                ListTile(
                  key: Key('teamPending-${inv.id}'),
                  leading: const Icon(Icons.mail_outline),
                  title: Text(inv.email),
                  trailing: TextButton(
                    onPressed: _busy != null
                        ? null
                        : () => _run(
                            'revoke',
                            () => ref
                                .read(teamRepositoryProvider)
                                .revokeInvite(inv.id),
                          ),
                    child: Text(l10n.teamRevoke),
                  ),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 12),
      Text(l10n.teamPrivacyNote, style: muted),
      const SizedBox(height: 16),
      if (myRole == TeamRole.owner)
        OutlinedButton.icon(
          key: const Key('teamDelete'),
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
            minimumSize: const Size(64, AppTheme.buttonHeight),
          ),
          onPressed: _busy != null ? null : _delete,
          icon: const Icon(Icons.delete_outline),
          label: Text(l10n.teamDelete),
        )
      else
        OutlinedButton.icon(
          key: const Key('teamLeave'),
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
            minimumSize: const Size(64, AppTheme.buttonHeight),
          ),
          onPressed: _busy != null ? null : _leave,
          icon: const Icon(Icons.logout),
          label: Text(l10n.teamLeave),
        ),
    ];
  }

  /// A csapat előfizetése: csak a tulajdonos fizet, és csak ott, ahol
  /// vásárolni lehet (web, Windows, Linux).
  List<Widget> _billing(Team team, TeamRole myRole, TextStyle? muted) {
    final l10n = context.l10n;
    if (myRole != TeamRole.owner) {
      return [
        const SizedBox(height: 8),
        Text(l10n.teamOwnerPays, style: muted),
      ];
    }
    if (!subscriptionPurchaseAvailable) return const [];
    if (team.paddleActive || team.hasPaddleCustomer) {
      return [
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('teamManage'),
          onPressed: _busy != null ? null : () => _paddle('portal'),
          icon: _busyIcon('portal', Icons.open_in_new),
          label: Text(l10n.subscriptionManage),
        ),
        if (!team.paddleActive) ..._buyButtons(),
      ];
    }
    return _buyButtons();
  }

  List<Widget> _buyButtons() {
    final l10n = context.l10n;
    return [
      const SizedBox(height: 12),
      FilledButton.icon(
        key: const Key('teamBuyYearly'),
        onPressed: _busy != null ? null : () => _paddle('team.yearly'),
        icon: _busyIcon('team.yearly', Icons.groups),
        label: Text(l10n.teamBuyYearly),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const Key('teamBuyMonthly'),
        onPressed: _busy != null ? null : () => _paddle('team.monthly'),
        icon: _busyIcon('team.monthly', Icons.calendar_month),
        label: Text(l10n.teamBuyMonthly),
      ),
    ];
  }
}

String roleLabel(AppLocalizations l10n, TeamRole role) => switch (role) {
  TeamRole.owner => l10n.teamRoleOwner,
  TeamRole.admin => l10n.teamRoleAdmin,
  TeamRole.member => l10n.teamRoleMember,
};

String teamErrorText(AppLocalizations l10n, TeamError e) => switch (e) {
  TeamError.alreadyInTeam => l10n.teamErrorAlreadyInTeam,
  TeamError.alreadyMember => l10n.teamErrorAlreadyMember,
  TeamError.invalidEmail => l10n.valEmailInvalid,
  TeamError.wrongEmail => l10n.shareErrorWrongEmail,
  TeamError.activeSubscription => l10n.teamErrorActiveSubscription,
  TeamError.permission => l10n.teamErrorPermission,
  TeamError.notPending || TeamError.other => l10n.shareErrorGeneric,
};

/// Tag eltávolítása: ki vegye át a csapatprojektjeit.
class _RemoveMemberForm extends StatefulWidget {
  const _RemoveMemberForm({
    required this.member,
    required this.heirs,
    required this.initial,
  });

  final TeamMember member;
  final List<TeamMember> heirs;
  final String initial;

  @override
  State<_RemoveMemberForm> createState() => _RemoveMemberFormState();
}

class _RemoveMemberFormState extends State<_RemoveMemberForm> {
  late String _heir = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AdaptiveForm(
      title: Text(l10n.teamRemoveTitle(widget.member.label)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(l10n.teamRemoveMessage),
          AdaptiveDropdown<String>(
            key: const Key('teamHeir'),
            value: _heir,
            sheetTitle: l10n.teamRemoveMessage,
            items: [
              for (final h in widget.heirs)
                DropdownMenuItem(value: h.uid, child: Text(h.label)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _heir = v);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(64, AppTheme.buttonHeight),
          ),
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('teamRemoveConfirm'),
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: () => Navigator.pop(context, _heir),
          child: Text(l10n.teamRemove),
        ),
      ],
    );
  }
}
