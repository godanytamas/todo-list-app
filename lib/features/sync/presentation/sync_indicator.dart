import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../application/connectivity.dart';

/// A jegyzet szinkron állapota a fejlécben, a címe után:
///
/// - zöld korongban pipa: minden változás a szerveren van;
/// - forgó jelző: a változás éppen megy fel;
/// - piros korongban „x”: nincs kapcsolat, vagy a mentés nem sikerült.
class NoteSyncIndicator extends ConsumerStatefulWidget {
  const NoteSyncIndicator({super.key, required this.noteId});

  final String noteId;

  @override
  ConsumerState<NoteSyncIndicator> createState() => _NoteSyncIndicatorState();
}

class _NoteSyncIndicatorState extends ConsumerState<NoteSyncIndicator> {
  StreamSubscription<SyncError>? _errors;

  /// A legutóbbi mentés hibával tért vissza (a következő írásig).
  bool _failed = false;

  String get _path => 'notes/${widget.noteId}';

  @override
  void initState() {
    super.initState();
    _errors = SyncErrors.stream.listen((e) {
      if (e.path == _path && mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    unawaited(_errors?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Új írás indul: a korábbi hiba már nem érvényes.
    void clearOnWork(AsyncValue<bool>? _, AsyncValue<bool> next) {
      if (next.value == true && _failed) setState(() => _failed = false);
    }

    ref.listen(docPendingProvider(_path), clearOnWork);
    ref.listen(
      docLocalBusyProvider(_path),
      (_, busy) => clearOnWork(null, AsyncValue.data(busy)),
    );
    final online = ref.watch(onlineProvider).value ?? true;
    final pending = ref.watch(docPendingProvider(_path)).value ?? false;
    final busy = ref.watch(docLocalBusyProvider(_path));
    final state = !online
        ? SyncDotState.offline
        : _failed
        ? SyncDotState.failed
        : pending || busy
        ? SyncDotState.syncing
        : SyncDotState.synced;
    return SyncDot(state: state);
  }
}

enum SyncDotState { synced, syncing, failed, offline }

/// Kis jelző: pipa vagy „x” korongban (körülötte világosabb gyűrűvel),
/// illetve forgó jelző szinkronizálás közben.
class SyncDot extends StatelessWidget {
  const SyncDot({super.key, required this.state});

  final SyncDotState state;

  static const double size = 22;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = switch (state) {
      SyncDotState.synced => l10n.syncStateSynced,
      SyncDotState.syncing => l10n.syncStateSyncing,
      SyncDotState.failed => l10n.syncStateFailed,
      SyncDotState.offline => l10n.syncStateOffline,
    };
    final Widget dot = switch (state) {
      SyncDotState.synced => _disc(
        key: const ValueKey('noteSynced'),
        halo: AppColors.syncOkHalo,
        fill: AppColors.syncOk,
        icon: Icons.check_rounded,
      ),
      SyncDotState.syncing => const SizedBox(
        key: ValueKey('noteSyncing'),
        width: size,
        height: size,
        child: Padding(
          padding: EdgeInsets.all(3),
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: AppColors.syncBusy,
            backgroundColor: AppColors.syncBusyHalo,
          ),
        ),
      ),
      _ => _disc(
        key: const ValueKey('noteNotSynced'),
        halo: AppColors.syncNotSyncedHalo,
        fill: AppColors.syncNotSynced,
        icon: Icons.close_rounded,
      ),
    };
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: dot,
        ),
      ),
    );
  }

  static Widget _disc({
    required Key key,
    required Color halo,
    required Color fill,
    required IconData icon,
  }) => Container(
    key: key,
    width: size,
    height: size,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(shape: BoxShape.circle, color: halo),
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
      child: Icon(icon, size: 12, color: AppColors.onSyncDark),
    ),
  );
}

/// Amíg látszik, a felső szinkron sáv offline / szinkronizálás jelzése
/// rejtve marad (a képernyő maga mutatja az állapotot).
class HideSyncBar extends ConsumerStatefulWidget {
  const HideSyncBar({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<HideSyncBar> createState() => _HideSyncBarState();
}

class _HideSyncBarState extends ConsumerState<HideSyncBar> {
  late final SyncBarHidden _hidden = ref.read(syncBarHiddenProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Build közben nem módosítható más provider.
    scheduleMicrotask(() => _hidden.add(1));
  }

  @override
  void dispose() {
    final hidden = _hidden;
    scheduleMicrotask(() => hidden.add(-1));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
