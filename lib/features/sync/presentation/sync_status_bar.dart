import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../application/connectivity.dart';
import '../application/sync_conflicts.dart';

enum _BarKind { conflict, offline, syncing, done }

/// Szinkron állapotsáv az app tetején, minden képernyő fölött:
///
/// - **offline**: nincs kapcsolat a szerverrel; a változások az eszközön
///   megmaradnak (a várakozók száma is látszik);
/// - **szinkronizálás**: a kapcsolat visszatért, a függő változások
///   felmennek;
/// - **kész**: rövid visszajelzés, hogy minden felért;
/// - **ütközés**: valaki felülírta egy változásunkat; a „Megnézem” gomb
///   megnyitja a döntést ([onReviewConflicts]).
///
/// Ha nincs mit jelezni, a sáv nem foglal helyet.
class SyncStatusBar extends ConsumerStatefulWidget {
  const SyncStatusBar({
    super.key,
    required this.child,
    required this.onReviewConflicts,
  });

  final Widget child;
  final VoidCallback onReviewConflicts;

  @override
  ConsumerState<SyncStatusBar> createState() => _SyncStatusBarState();
}

class _SyncStatusBarState extends ConsumerState<SyncStatusBar> {
  /// Offline voltunk, és a függő változások még nem mentek fel.
  bool _recovering = false;
  bool _showDone = false;
  Timer? _doneTimer;

  @override
  void dispose() {
    _doneTimer?.cancel();
    super.dispose();
  }

  void _update() {
    final online = ref.read(onlineProvider).value ?? true;
    final pending = ref.read(pendingWritesProvider).value ?? 0;
    if (!online) {
      _doneTimer?.cancel();
      setState(() {
        _recovering = true;
        _showDone = false;
      });
      return;
    }
    if (_recovering && pending == 0) {
      setState(() {
        _recovering = false;
        _showDone = true;
      });
      _doneTimer?.cancel();
      _doneTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _showDone = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(onlineProvider, (_, _) => _update());
    ref.listen(pendingWritesProvider, (_, _) => _update());
    final online = ref.watch(onlineProvider).value ?? true;
    final pending = ref.watch(pendingWritesProvider).value ?? 0;
    final conflicts = ref.watch(syncConflictsProvider).length;
    // Az ütközésen kívül a képernyő maga jelezheti az állapotot.
    final hidden = ref.watch(syncBarHiddenProvider) > 0;
    final kind = conflicts > 0
        ? _BarKind.conflict
        : hidden
        ? null
        : !online
        ? _BarKind.offline
        : _recovering && pending > 0
        ? _BarKind.syncing
        : _showDone
        ? _BarKind.done
        : null;
    final mq = MediaQuery.of(context);
    return Column(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: kind == null
              ? const SizedBox(width: double.infinity)
              : _Bar(
                  kind: kind,
                  pending: pending,
                  conflicts: conflicts,
                  onReview: widget.onReviewConflicts,
                ),
        ),
        Expanded(
          // Mindig ugyanaz a fa (az alatta lévő képernyők állapota
          // megmarad); a sáv alatt a felső biztonsági sáv már nem kell.
          child: MediaQuery(
            data: kind == null ? mq : mq.removePadding(removeTop: true),
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.kind,
    required this.pending,
    required this.conflicts,
    required this.onReview,
  });

  final _BarKind kind;
  final int pending;
  final int conflicts;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (bg, fg, icon, text) = switch (kind) {
      _BarKind.conflict => (
        AppColors.syncConflict,
        AppColors.onSyncLight,
        Icons.warning_amber_rounded,
        l10n.syncConflictBanner(conflicts),
      ),
      _BarKind.offline => (
        AppColors.syncOffline,
        AppColors.onSyncDark,
        Icons.cloud_off_rounded,
        pending > 0
            ? '${l10n.syncOffline} · ${l10n.syncOfflinePending(pending)}'
            : l10n.syncOffline,
      ),
      _BarKind.syncing => (
        AppColors.syncSyncing,
        AppColors.onSyncLight,
        Icons.sync_rounded,
        l10n.syncSyncing(pending),
      ),
      _BarKind.done => (
        AppColors.syncDone,
        AppColors.onSyncDark,
        Icons.cloud_done_rounded,
        l10n.syncDone,
      ),
    };
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: fg);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        color: bg,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 28),
              child: Row(
                key: const Key('syncStatusBar'),
                spacing: 8,
                children: [
                  Icon(icon, size: 18, color: fg),
                  Expanded(
                    child: Text(
                      text,
                      style: style,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (kind == _BarKind.conflict)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: fg,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: onReview,
                      child: Text(l10n.syncConflictReview),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
