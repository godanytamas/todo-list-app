import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/project_invite.dart';
import '../project_sharing_actions.dart';

/// Függő meghívó kártyája: ki, melyik projektbe; elfogadás / elutasítás.
class InviteCard extends ConsumerStatefulWidget {
  const InviteCard({super.key, required this.invite});

  final ProjectInvite invite;

  @override
  ConsumerState<InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends ConsumerState<InviteCard> {
  /// A folyamatban lévő válasz (true: elfogadás, false: elutasítás).
  bool? _pending;

  bool get _busy => _pending != null;

  Future<void> _respond(bool accept) async {
    setState(() => _pending = accept);
    await respondToInviteFlow(context, ref, widget.invite, accept: accept);
    if (mounted) setState(() => _pending = null);
  }

  Widget _spinner(Color color) => SizedBox.square(
    key: const Key('inviteBusy'),
    dimension: 18,
    child: CircularProgressIndicator(strokeWidth: 2, color: color),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final i = widget.invite;
    return Card(
      key: Key('inviteCard-${i.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                  ),
                  child: Icon(
                    Icons.group_add_outlined,
                    color: scheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        i.projectName,
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        l10n.shareInvitedBy(
                          i.invitedByName.isEmpty
                              ? l10n.inviteSomeone
                              : i.invitedByName,
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  key: Key('inviteDecline-${i.id}'),
                  onPressed: _busy ? null : () => unawaited(_respond(false)),
                  child: _pending == false
                      ? _spinner(scheme.primary)
                      : Text(l10n.inviteDecline),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: Key('inviteAccept-${i.id}'),
                  onPressed: _busy ? null : () => unawaited(_respond(true)),
                  child: _pending == true
                      ? _spinner(scheme.primary)
                      : Text(l10n.inviteAccept),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
