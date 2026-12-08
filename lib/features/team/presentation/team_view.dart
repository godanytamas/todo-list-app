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
import '../../subscription/data/subscription_repository.dart'
    show SubscriptionException, SubscriptionError;
import '../../subscription/domain/subscription.dart';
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
      if (mounted) showSnack(context, teamErrorText(l10n, e.error, e.detail));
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
    await _run('create', () async {
      final id = await ref.read(teamRepositoryProvider).create(name);
      if (id.isNotEmpty) {
        ref.read(teamViewSelectionProvider.notifier).select(id);
      }
    });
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
    await _run(
      'rename',
      () => ref.read(teamRepositoryProvider).rename(team.id, name),
    );
  }

  Future<void> _invite(Team team, int pendingCount) async {
    final l10n = context.l10n;
    // Csak annyi tag és függő meghívó lehet, ahány hely ki van fizetve.
    if (team.members.length + pendingCount >= team.seats) {
      await _seatsFull(team);
      return;
    }
    final email = await showTextInputDialog(
      context,
      title: l10n.teamInvite,
      hint: l10n.teamInviteEmailHint,
      confirmLabel: l10n.teamInvite,
      email: true,
    );
    if (email == null || !mounted) return;
    setState(() => _busy = 'invite');
    try {
      final mailed = await ref
          .read(teamRepositoryProvider)
          .invite(team.id, email);
      if (mounted) {
        showSnack(context, mailed ? l10n.teamInviteSent : l10n.teamInviteSaved);
      }
    } on TeamException catch (e) {
      if (!mounted) return;
      if (e.error == TeamError.seatsFull) {
        setState(() => _busy = null);
        await _seatsFull(team);
        return;
      }
      showSnack(context, teamErrorText(l10n, e.error, e.detail));
    } catch (_) {
      if (mounted) showSnack(context, l10n.shareErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  /// Elfogytak a fizetett helyek: a tulajdonos növelheti a számukat.
  Future<void> _seatsFull(Team team) async {
    final l10n = context.l10n;
    final owner = team.roleOf(ref.read(currentUidProvider)) == TeamRole.owner;
    if (!owner) {
      await showMessageDialog(
        context,
        title: l10n.teamSeatsFullTitle,
        message: l10n.teamSeatsFullAskOwner,
      );
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: l10n.teamSeatsFullTitle,
      message: l10n.teamSeatsFullMessage,
      confirmLabel: l10n.teamSeatsChange,
      destructive: false,
    );
    if (ok && mounted) await _editSeats(team);
  }

  /// A fizetett helyek számának módosítása (csak a tulajdonos).
  Future<void> _editSeats(Team team) async {
    final pending = ref.read(teamInvitesProvider).value ?? const [];
    final minSeats = [
      teamMinSeats,
      team.members.length + pending.length,
    ].reduce((a, b) => a > b ? a : b);
    final seats = await showAdaptiveForm<int>(
      context,
      builder: (_) => _SeatsForm(
        initial: team.seats < minSeats ? minSeats : team.seats,
        current: team.seats,
        min: minSeats,
        paid: team.paddleActive,
      ),
    );
    if (seats == null || seats == team.seats || !mounted) return;
    // Élő előfizetés mellett a növelés azonnal számlázott módosítás: ezt
    // külön is meg kell erősíteni (második lépés).
    if (team.paddleActive && seats > team.seats) {
      final l10n = context.l10n;
      final ok = await showConfirmDialog(
        context,
        title: l10n.teamSeatsConfirmTitle,
        message: l10n.teamSeatsConfirmMessage(team.seats, seats),
        confirmLabel: l10n.teamSeatsConfirmAction,
        destructive: false,
      );
      if (!ok || !mounted) return;
    }
    await _run(
      'seats',
      () => ref.read(teamRepositoryProvider).setSeats(team.id, seats),
      done: context.l10n.teamSeatsSaved(seats),
    );
  }

  /// Egy tag műveletei alsó lapon / párbeszédablakban.
  Future<void> _memberActions(Team team, TeamMember m, TeamRole myRole) async {
    final l10n = context.l10n;
    final me = ref.read(currentUidProvider);
    final canRole = myRole == TeamRole.owner && m.role != TeamRole.owner;
    final canTransfer = myRole == TeamRole.owner && m.role != TeamRole.owner;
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
            if (canTransfer)
              ListTile(
                key: const Key('teamTransferOwner'),
                leading: const Icon(Icons.swap_horiz),
                title: Text(l10n.teamTransferOwner),
                onTap: () => Navigator.pop(context, 'transfer'),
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
        await _run('role', () => repo.setRole(team.id, m.uid, TeamRole.admin));
      case 'member':
        await _run('role', () => repo.setRole(team.id, m.uid, TeamRole.member));
      case 'transfer':
        final ok = await showConfirmDialog(
          context,
          title: l10n.teamTransferOwner,
          message: l10n.teamTransferMessage(m.label),
          confirmLabel: l10n.teamTransferConfirm,
        );
        if (!ok || !mounted) return;
        await _run(
          'transfer',
          () => repo.transferOwnership(team.id, m.uid),
          done: l10n.teamTransferred(m.label),
        );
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
          () => repo.removeMember(team.id, m.uid, takeoverBy: heir),
          done: l10n.teamRemoved,
        );
    }
  }

  Future<void> _leave(Team team) async {
    final l10n = context.l10n;
    // Az utolsó tulajdonos előbb átadja a csapatot, vagy megszünteti.
    if (team.roleOf(ref.read(currentUidProvider)) == TeamRole.owner) {
      await showMessageDialog(
        context,
        title: l10n.teamLeave,
        message: l10n.teamOwnerMustTransfer,
      );
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: l10n.teamLeave,
      message: l10n.teamLeaveMessage,
      confirmLabel: l10n.teamLeave,
    );
    if (!ok || !mounted) return;
    await _run('leave', () async {
      await ref.read(teamRepositoryProvider).leave(team.id);
      ref.read(teamViewSelectionProvider.notifier).select(null);
    });
  }

  Future<void> _delete(Team team) async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.teamDelete,
      message: l10n.teamDeleteMessage,
      confirmLabel: l10n.teamDelete,
    );
    if (!ok || !mounted) return;
    await _run('delete', () async {
      await ref.read(teamRepositoryProvider).delete(team.id);
      ref.read(teamViewSelectionProvider.notifier).select(null);
    });
  }

  /// Csapat előfizetés vagy ügyfélportál (csak a tulajdonos).
  Future<void> _paddle(Team team, String what) async {
    final l10n = context.l10n;
    final repo = ref.read(subscriptionRepositoryProvider);
    // A saját Pro a Team mellett is megmarad (külön kezelendő): figyelmeztetés
    // a dupla fizetésre.
    final sub = ref.read(subscriptionProvider).value ?? Subscription.none;
    if (what != 'portal' && sub.ownEffective != Tier.free && !sub.onTrial) {
      final ok = await showConfirmDialog(
        context,
        title: l10n.teamDoublePayTitle,
        message: l10n.teamDoublePayMessage,
        confirmLabel: l10n.teamDoublePayContinue,
        destructive: false,
      );
      if (!ok || !mounted) return;
    }
    setState(() => _busy = what);
    try {
      final url = what == 'portal'
          ? await repo.portalUrl(teamId: team.id)
          : await repo.checkoutUrl(what, teamId: team.id);
      await openExternalLink(url);
    } catch (_) {
      if (mounted) showSnack(context, l10n.subscriptionPaymentFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  /// Csomagváltás arányos jóváírással (havi ↔ éves, vagy Team → saját Pro).
  Future<void> _changePlan(Team team) async {
    final l10n = context.l10n;
    final plan = await showAdaptiveSheet<String>(
      context,
      builder: (context) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              title: Text(
                l10n.subscriptionChangePlan,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              subtitle: Text(l10n.subscriptionChangePlanHint),
            ),
            const Divider(height: 1),
            for (final (key, label) in [
              ('team.monthly', l10n.teamBuyMonthly),
              ('team.yearly', l10n.teamBuyYearly),
              ('pro.monthly', l10n.teamToProMonthly),
              ('pro.yearly', l10n.teamToProYearly),
            ])
              ListTile(
                key: Key('teamPlan-$key'),
                title: Text(label),
                onTap: () => Navigator.pop(context, key),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (plan == null || !mounted) return;
    if (plan.startsWith('pro.')) {
      final ok = await showConfirmDialog(
        context,
        title: l10n.teamToProTitle,
        message: l10n.teamToProMessage,
        confirmLabel: l10n.subscriptionChangePlan,
      );
      if (!ok || !mounted) return;
    }
    setState(() => _busy = 'plan');
    try {
      await ref
          .read(subscriptionRepositoryProvider)
          .changePlan(plan, teamId: team.id);
      if (mounted) showSnack(context, l10n.subscriptionPlanChanged);
    } on SubscriptionException catch (e) {
      if (mounted) showSnack(context, subscriptionErrorText(l10n, e.error));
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
    final teams = ref.watch(myTeamsProvider).value ?? const <Team>[];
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
                if (invites.isNotEmpty) ...[
                  SettingsHeading(l10n.teamInvitesForMe),
                  for (final inv in invites) _myInviteCard(inv),
                ],
                if (team == null)
                  ..._noTeam(muted)
                else ...[
                  _teamPicker(teams, team),
                  ..._teamBody(team, muted),
                ],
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

  /// Csapatválasztó (több csapatnál) és új csapat létrehozása.
  Widget _teamPicker(List<Team> teams, Team team) {
    final l10n = context.l10n;
    final picker = teams.length >= 2;
    final row = Row(
      spacing: 8,
      // Ha látszik a választó, a gomb ugyanolyan magas, mint ő.
      crossAxisAlignment: picker
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.center,
      children: [
        Expanded(
          child: !picker
              ? const SizedBox.shrink()
              : AdaptiveDropdown<String>(
                  key: ValueKey('teamPicker-${team.id}'),
                  value: team.id,
                  sheetTitle: l10n.teamPick,
                  decoration: InputDecoration(labelText: l10n.teamPick),
                  items: [
                    for (final t in teams)
                      DropdownMenuItem(value: t.id, child: Text(t.name)),
                  ],
                  onChanged: (v) =>
                      ref.read(teamViewSelectionProvider.notifier).select(v),
                ),
        ),
        TextButton.icon(
          key: const Key('teamCreateAnother'),
          onPressed: _busy != null ? null : _create,
          icon: _busyIcon('create', Icons.group_add_outlined),
          label: Text(l10n.teamCreate),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: picker ? IntrinsicHeight(child: row) : row,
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
    final pending =
        ref.watch(teamInvitesProvider).value ?? const <TeamInvite>[];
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.teamSeatsUsed(
                        team.members.length + pending.length,
                        team.seats,
                      ),
                      key: const Key('teamSeats'),
                    ),
                  ),
                  if (myRole == TeamRole.owner)
                    TextButton(
                      key: const Key('teamSeatsChange'),
                      onPressed: _busy != null ? null : () => _editSeats(team),
                      child: Text(l10n.teamSeatsChange),
                    ),
                ],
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
              onPressed: _busy != null
                  ? null
                  : () => _invite(team, pending.length),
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
      if (pending.isNotEmpty && myRole.canManage) ...[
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
      if (myRole == TeamRole.owner && team.members.length < 2)
        OutlinedButton.icon(
          key: const Key('teamDelete'),
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
            minimumSize: const Size(64, AppTheme.buttonHeight),
          ),
          onPressed: _busy != null ? null : () => _delete(team),
          icon: const Icon(Icons.delete_outline),
          label: Text(l10n.teamDelete),
        )
      else ...[
        OutlinedButton.icon(
          key: const Key('teamLeave'),
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
            minimumSize: const Size(64, AppTheme.buttonHeight),
          ),
          onPressed: _busy != null ? null : () => _leave(team),
          icon: const Icon(Icons.logout),
          label: Text(l10n.teamLeave),
        ),
        if (myRole == TeamRole.owner) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('teamDelete'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              minimumSize: const Size(64, AppTheme.buttonHeight),
            ),
            onPressed: _busy != null ? null : () => _delete(team),
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.teamDelete),
          ),
        ],
      ],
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
          onPressed: _busy != null ? null : () => _paddle(team, 'portal'),
          icon: _busyIcon('portal', Icons.open_in_new),
          label: Text(l10n.subscriptionManage),
        ),
        if (team.paddleActive) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('teamChangePlan'),
            onPressed: _busy != null ? null : () => _changePlan(team),
            icon: _busyIcon('plan', Icons.swap_vert),
            label: Text(l10n.subscriptionChangePlan),
          ),
        ],
        if (!team.paddleActive) ..._buyButtons(team),
      ];
    }
    return _buyButtons(team);
  }

  List<Widget> _buyButtons(Team team) {
    final l10n = context.l10n;
    return [
      const SizedBox(height: 12),
      FilledButton.icon(
        key: const Key('teamBuyYearly'),
        onPressed: _busy != null ? null : () => _paddle(team, 'team.yearly'),
        icon: _busyIcon('team.yearly', Icons.groups),
        label: Text(l10n.teamBuyYearly),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const Key('teamBuyMonthly'),
        onPressed: _busy != null ? null : () => _paddle(team, 'team.monthly'),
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

String teamErrorText(
  AppLocalizations l10n,
  TeamError e, [
  String detail = '',
]) => switch (e) {
  TeamError.paddle => l10n.teamErrorPaddle(detail.isEmpty ? '-' : detail),
  TeamError.alreadyInTeam => l10n.teamErrorAlreadyInTeam,
  TeamError.seatsFull => l10n.teamSeatsFullMessage,
  TeamError.seatsInUse => l10n.teamSeatsInUse,
  TeamError.ownerMustTransfer => l10n.teamOwnerMustTransfer,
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

String subscriptionErrorText(AppLocalizations l10n, SubscriptionError e) =>
    switch (e) {
      SubscriptionError.samePlan => l10n.subscriptionSamePlan,
      SubscriptionError.alreadySubscribed => l10n.subscriptionAlreadyPro,
      SubscriptionError.noSubscription => l10n.subscriptionNoActive,
      SubscriptionError.cancelFirst => l10n.accountDeleteCancelFirst,
      SubscriptionError.cancelTeamFirst => l10n.accountDeleteCancelTeamFirst,
      SubscriptionError.other => l10n.subscriptionPaymentFailed,
    };

/// A fizetett helyek száma: léptető, a tagok és a függő meghívók száma
/// alá nem mehet.
class _SeatsForm extends StatefulWidget {
  const _SeatsForm({
    required this.initial,
    required this.current,
    required this.min,
    this.paid = false,
  });

  final int initial;

  /// A jelenleg fizetett helyek száma.
  final int current;
  final int min;

  /// Élő előfizetés: a változást a Paddle arányosan számlázza.
  final bool paid;

  @override
  State<_SeatsForm> createState() => _SeatsFormState();
}

class _SeatsFormState extends State<_SeatsForm> {
  late int _seats = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final increase = widget.paid && _seats > widget.current;
    return AdaptiveForm(
      title: Text(l10n.teamSeatsChange),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 16,
            children: [
              IconButton.outlined(
                key: const Key('teamSeatsMinus'),
                onPressed: _seats > widget.min
                    ? () => setState(() => _seats--)
                    : null,
                icon: const Icon(Icons.remove),
              ),
              Text(
                '$_seats',
                key: const Key('teamSeatsValue'),
                style: theme.textTheme.headlineMedium,
              ),
              IconButton.outlined(
                key: const Key('teamSeatsPlus'),
                onPressed: _seats < 1000
                    ? () => setState(() => _seats++)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          Text(
            widget.paid
                ? l10n.teamSeatsProrated
                : l10n.teamSeatsMinHint(widget.min),
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          // Élő előfizetésnél a növelés automatikusan módosítja és
          // azonnal számlázza az előfizetést: ezt jól láthatóan jelezzük.
          if (increase)
            Container(
              key: const Key('teamSeatsBillingWarning'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  Expanded(
                    child: Text(
                      l10n.teamSeatsIncreaseWarning(
                        _seats - widget.current,
                        _seats,
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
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
          key: const Key('teamSeatsSave'),
          onPressed: () => Navigator.pop(context, _seats),
          // Növelésnél még egy megerősítő lépés következik.
          child: Text(increase ? l10n.teamSeatsContinue : l10n.commonSave),
        ),
      ],
    );
  }
}
